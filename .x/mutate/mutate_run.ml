(* Mutation testing: build every mutant of a directory's implementations into
   its tests once, then run the tests with each mutant switched on. The build
   happens in a mirror of the repository, so the working tree and its build
   directory are never changed. *)

let usage =
  "Usage: mutate [--timeout SECONDS] DIRECTORY [TEST_DIRECTORY...]\n\
   Mutates the implementations in DIRECTORY and runs the tests in DIRECTORY\n\
   and in each TEST_DIRECTORY. Mutants that no test notices are listed."

let mirror = "_build_mut/src"

exception Failed of string

let fail message = raise (Failed message)
let read_file path = In_channel.with_open_bin path In_channel.input_all

let write_file path text =
  Out_channel.with_open_bin path (fun channel ->
      Out_channel.output_string channel text)

let rec make_directories path =
  if path <> "" && path <> "." && not (Sys.file_exists path) then (
    make_directories (Filename.dirname path);
    Sys.mkdir path 0o755)

let non_empty_lines text =
  String.split_on_char '\n' text |> List.filter (fun line -> line <> "")

let git arguments =
  match Exec.run ~timeout:120. ("git" :: arguments) with
  | { status = Exited 0; stdout; _ } -> stdout
  | { stderr; _ } -> fail ("git " ^ String.concat " " arguments ^ ": " ^ stderr)

(* Wrappers bind operands to names, which an allocation check may reject;
   the mirror builds without it. *)
let without_allocation_check text =
  let marker = "-zero-alloc-check all"
  and replacement = "-zero-alloc-check none" in
  let length = String.length marker in
  let output = Buffer.create (String.length text) in
  let rec go index =
    if index >= String.length text then ()
    else if
      index + length <= String.length text
      && String.equal (String.sub text index length) marker
    then (
      Buffer.add_string output replacement;
      go (index + length))
    else (
      Buffer.add_char output text.[index];
      go (index + 1))
  in
  go 0;
  Buffer.contents output

(* Functions marked [@zero_alloc] are checked even without the flag, so the
   whole workspace turns the check off. *)
let unchecked_allocation =
  "\n(env\n (_\n  (ocamlopt_flags\n   (:standard -zero-alloc-check none))))\n"

let place path text =
  let target = Filename.concat mirror path in
  if not (Sys.file_exists target && String.equal (read_file target) text) then (
    make_directories (Filename.dirname target);
    write_file target text)

(* Copy tracked and unignored files, changing only those that differ so the
   mirror's build stays incremental, and link submodules. *)
let synchronize () =
  let submodules =
    git [ "ls-files"; "--stage" ]
    |> non_empty_lines
    |> List.filter_map (fun line ->
           if String.starts_with ~prefix:"160000 " line then
             match String.index_opt line '\t' with
             | Some tab ->
                 Some (String.sub line (tab + 1) (String.length line - tab - 1))
             | None -> None
           else None)
  in
  git [ "ls-files"; "--cached"; "--others"; "--exclude-standard" ]
  |> non_empty_lines
  |> List.iter (fun path ->
         if
           (not (List.mem path submodules))
           && (not (String.starts_with ~prefix:"_build" path))
           && Sys.file_exists path
           && not (Sys.is_directory path)
         then
           let text = read_file path in
           place path
             (if String.equal path "dune-workspace" then
                text ^ unchecked_allocation
              else if String.equal (Filename.basename path) "dune" then
                without_allocation_check text
              else text));
  List.iter
    (fun path ->
      let target = Filename.concat mirror path in
      match Unix.lstat target with
      | _ -> ()
      | exception Unix.Unix_error (Unix.ENOENT, _, _) ->
          make_directories (Filename.dirname target);
          Unix.symlink (Filename.concat (Sys.getcwd ()) path) target)
    submodules

(* Allocation tests measure the compiled code, which the wrappers change; they
   are not run against mutants. *)
let modules suffix directory =
  Sys.readdir directory |> Array.to_list
  |> List.filter (fun name ->
         Filename.check_suffix name ".ml"
         && Bool.equal (Filename.check_suffix name "_test.ml") suffix
         && not (String.equal name "allocation_test.ml"))
  |> List.sort String.compare
  |> List.map (Filename.concat directory)

let snapshots directory =
  Sys.readdir directory |> Array.to_list
  |> List.filter (fun name -> Filename.check_suffix name ".snap")
  |> List.sort String.compare
  |> List.map (Filename.concat directory)
  |> List.filter (fun path -> not (Sys.is_directory path))

type target = {
  path : string;
  source : string;
  sites : Mutate.site list;
  mutable instrumented : Mutate.instrumented;
}

type outcome = Killed | Timed_out | Survived

let run_tests ~environment ~timeout tests =
  let rec go = function
    | [] -> Survived
    | test :: rest -> (
        let directory = Filename.dirname test in
        let previous = Sys.getcwd () in
        Sys.chdir directory;
        let result =
          Fun.protect
            ~finally:(fun () -> Sys.chdir previous)
            (fun () -> Exec.run ~environment ~timeout [ test ])
        in
        match result.status with
        | Exited 0 -> go rest
        | Timed_out -> Timed_out
        | Exited _ | Signaled _ -> Killed)
  in
  go tests

let environment mutant =
  let inherited =
    Unix.environment () |> Array.to_list
    |> List.filter (fun value ->
           not (String.starts_with ~prefix:"AGX_MUTANT=" value))
  in
  Array.of_list
    (match mutant with
    | Some id -> ("AGX_MUTANT=" ^ string_of_int id) :: inherited
    | None -> inherited)

let build targets files =
  let excluded = Hashtbl.create 16 in
  let rec attempt remaining =
    List.iter
      (fun target ->
        target.instrumented <-
          Mutate.instrument target.source
            (List.filter
               (fun (site : Mutate.site) -> not (Hashtbl.mem excluded site.id))
               target.sites);
        place target.path target.instrumented.text)
      targets;
    let result =
      Exec.run ~timeout:3600.
        ([ "dune"; "build"; "--root"; mirror; "--profile"; "release" ] @ files)
    in
    match result.status with
    | Exited 0 -> ()
    | _ ->
        let output = result.stdout ^ result.stderr in
        let located =
          Mutate.errors output
          |> List.filter_map (fun (location : Mutate.location) ->
                 match
                   List.find_opt
                     (fun target -> String.equal target.path location.file)
                     targets
                 with
                 | Some target ->
                     Mutate.site_at target.instrumented ~line:location.line
                       ~column:location.column
                 | None -> None)
        in
        if located = [] || remaining = 0 then
          fail ("the mirror does not build:\n" ^ output);
        List.iter (fun id -> Hashtbl.replace excluded id ()) located;
        attempt (remaining - 1)
  in
  attempt
    (List.fold_left
       (fun count target -> count + List.length target.sites)
       0 targets);
  Hashtbl.length excluded

let main () =
  let timeout, directories =
    match List.tl (Array.to_list Sys.argv) with
    | ("--help" | "-help" | "help") :: _ ->
        print_endline usage;
        exit 0
    | "--timeout" :: seconds :: rest -> (
        match float_of_string_opt seconds with
        | Some seconds when seconds > 0. -> (Some seconds, rest)
        | _ ->
            prerr_endline usage;
            exit 2)
    | rest -> (None, rest)
  in
  let directory, test_directories =
    match directories with
    | directory :: others -> (directory, directory :: others)
    | [] ->
        prerr_endline usage;
        exit 2
  in
  List.iter
    (fun directory ->
      if not (Sys.file_exists directory && Sys.is_directory directory) then (
        prerr_endline ("mutate: not a directory: " ^ directory);
        exit 2))
    test_directories;
  synchronize ();
  let targets =
    List.fold_left
      (fun (first, targets) path ->
        let source = read_file path in
        let sites =
          try Mutate.sites ~first source
          with Mutate.Syntax_error message -> fail (path ^ ": " ^ message)
        in
        ( first + List.length sites,
          {
            path;
            source;
            sites;
            instrumented = { text = source; regions = [] };
          }
          :: targets ))
      (0, []) (modules false directory)
    |> snd |> List.rev
  in
  let tests =
    List.concat_map (modules true) test_directories
    |> List.map (fun source ->
           let path = Filename.remove_extension source ^ ".exe" in
           ( path,
             Filename.concat (Sys.getcwd ())
               (Filename.concat mirror (Filename.concat "_build/default" path))
           ))
  in
  if tests = [] then fail ("no tests in " ^ String.concat " " test_directories);
  (* The executables run directly in Dune's build tree. Building an
     executable alone does not materialize the test's source snapshots. *)
  let files = List.map fst tests @ List.concat_map snapshots test_directories in
  let not_compiled = build targets files in
  let executables = List.map snd tests in
  let started = Unix.gettimeofday () in
  (match
     run_tests ~environment:(environment None) ~timeout:600. executables
   with
  | Survived -> ()
  | Killed | Timed_out ->
      List.iter
        (fun test ->
          let previous = Sys.getcwd () in
          Sys.chdir (Filename.dirname test);
          let result =
            Fun.protect
              ~finally:(fun () -> Sys.chdir previous)
              (fun () ->
                Exec.run ~environment:(environment None) ~timeout:600. [ test ])
          in
          if result.status <> Exited 0 then
            fail
              (Printf.sprintf "%s fails with every mutant switched off:\n%s%s"
                 test result.stdout result.stderr))
        executables);
  let timeout =
    match timeout with
    | Some seconds -> seconds
    | None -> Float.max 2. (10. *. (Unix.gettimeofday () -. started))
  in
  let killed = ref 0 and timed_out = ref 0 and survived = ref [] in
  List.iter
    (fun target ->
      List.iter
        (fun (site : Mutate.site) ->
          if List.mem_assoc site.id target.instrumented.regions then
            match
              run_tests
                ~environment:(environment (Some site.id))
                ~timeout executables
            with
            | Killed -> incr killed
            | Timed_out -> incr timed_out
            | Survived -> survived := (target.path, site) :: !survived)
        target.sites)
    targets;
  let sites =
    List.fold_left
      (fun count target -> count + List.length target.sites)
      0 targets
  in
  let mutants = !killed + !timed_out + List.length !survived in
  Printf.printf
    "%s: %d sites, %d left out, %d mutants: %d killed, %d timed out, %d survived\n"
    directory sites (sites - mutants) mutants !killed !timed_out
    (List.length !survived);
  if not_compiled > 0 then
    Printf.printf "%d sites did not compile and were left out\n" not_compiled;
  List.iter
    (fun (path, (site : Mutate.site)) ->
      Printf.printf "  %s:%d:%d  %s\n" path site.line site.column
        site.description)
    (List.rev !survived)

let () =
  try main ()
  with Failed message ->
    prerr_endline ("mutate: " ^ message);
    exit 1
