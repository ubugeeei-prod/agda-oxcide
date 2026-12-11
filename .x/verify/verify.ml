(* Developer orchestration only. None of these processes are part of agx's
   compiler pipeline or distributed runtime. Arguments never pass through a shell. *)

exception Failed of string

let fail message = raise (Failed message)
let log_number = ref 0
let native_cases = ref 0

type verification = Incremental | Full | Uncached

let excerpt_limit () =
  if Sys.getenv_opt "AGX_DEV_OUTPUT" = Some "compact" then 1600 else 8000

let make_progress () =
  let mode =
    if Sys.getenv_opt "AGX_DEV_OUTPUT" = Some "compact" then Progress.Compact
    else Rich
  in
  let interactive = Unix.isatty Unix.stdout in
  let preference =
    match Sys.getenv_opt "AGX_DEV_COLOR" with
    | Some "always" -> Progress.Always
    | Some "never" -> Never
    | _ -> Auto
  in
  let color =
    Progress.color_enabled preference ~interactive
      ~no_color:(Sys.getenv_opt "NO_COLOR" <> None)
      ~term:(Sys.getenv_opt "TERM")
  in
  Progress.create ~mode ~interactive ~color
    ~write:(fun text ->
      print_string text;
      flush stdout)
    ()

let phase ?(announce = false) progress label action =
  Progress.start ~announce progress label;
  match action () with
  | detail -> Progress.finish ~detail progress
  | exception error ->
      Progress.fail progress;
      raise error

let count_cases text =
  String.split_on_char '\n' text
  |> List.fold_left
       (fun count line ->
         match List.rev (String.split_on_char ' ' line) with
         | "passed" :: "cases" :: "named" :: number :: _ ->
             count + Option.value ~default:0 (int_of_string_opt number)
         | _ -> count)
       0

let rec make_directory path =
  if path <> "." && not (Sys.file_exists path) then (
    make_directory (Filename.dirname path);
    Unix.mkdir path 0o755)

let read_file path = In_channel.with_open_bin path In_channel.input_all
let log_directory () = Printf.sprintf ".tools/check_logs/%d" (Unix.getpid ())

let spawn_logged arguments =
  incr log_number;
  let directory = log_directory () in
  make_directory directory;
  let path = Printf.sprintf "%s/command_%04d.log" directory !log_number in
  let descriptor =
    Unix.openfile path [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o600
  in
  let process =
    Fun.protect
      ~finally:(fun () -> Unix.close descriptor)
      (fun () ->
        Unix.create_process arguments.(0) arguments Unix.stdin descriptor
          descriptor)
  in
  (process, path)

let command_output ~expected arguments status path =
  let output = read_file path in
  match status with
  | Unix.WEXITED code when code = expected -> output
  | _ ->
      let excerpt =
        Progress.failure_excerpt ~limit:(excerpt_limit ()) ~stdout:output
          ~stderr:""
      in
      fail
        (Printf.sprintf "%s failed; expected exit %d; full log: %s\n%s"
           (String.concat " " arguments)
           expected path excerpt)

let run ?(expected = 0) arguments =
  let process, path = spawn_logged (Array.of_list arguments) in
  let _, status = Unix.waitpid [] process in
  command_output ~expected arguments status path

(* Machine-readable output must never include progress messages from stderr.
   Keep both streams as evidence, including failed and cold-cache requests. *)
let run_stdout arguments =
  let result = Exec.run ~timeout:300. ~max_output:8_388_608 arguments in
  incr log_number;
  let directory = log_directory () in
  make_directory directory;
  let base = Printf.sprintf "%s/command_%04d" directory !log_number in
  let save suffix text =
    Out_channel.with_open_bin (base ^ suffix) (fun channel ->
        output_string channel text)
  in
  save ".stdout.log" result.stdout;
  save ".stderr.log" result.stderr;
  match result.status with
  | Exec.Exited 0 -> result.stdout
  | _ ->
      fail
        (Printf.sprintf "%s failed; full logs: %s.*.log\n%s"
           (String.concat " " arguments)
           base
           (Progress.failure_excerpt ~limit:(excerpt_limit ())
              ~stdout:result.stdout ~stderr:result.stderr))

let progress_environment ~mode =
  let retained =
    Unix.environment () |> Array.to_list
    |> List.filter (fun entry ->
           not
             (String.starts_with ~prefix:"AGX_TEST_PROGRESS=" entry
             || mode = Uncached
                && String.starts_with ~prefix:"DUNE_CACHE=" entry))
  in
  let cache = if mode = Uncached then [ "DUNE_CACHE=disabled" ] else [] in
  Array.of_list ("AGX_TEST_PROGRESS=1" :: (cache @ retained))

let run_live ~mode progress label arguments =
  Progress.start progress label;
  let environment = progress_environment ~mode in
  try
    let result =
      Exec.run ~environment ~timeout:5400.
        ~max_output:(64 * 1024 * 1024)
        ~on_output:(Progress.feed progress) arguments
    in
    incr log_number;
    let directory = log_directory () in
    make_directory directory;
    let base = Printf.sprintf "%s/command_%04d" directory !log_number in
    List.iter
      (fun (suffix, text) ->
        Out_channel.with_open_bin (base ^ suffix) (fun channel ->
            output_string channel text))
      [ (".stdout.log", result.stdout); (".stderr.log", result.stderr) ];
    if result.status <> Exec.Exited 0 then
      fail
        (Printf.sprintf "%s failed; full logs: %s.*.log\n%s"
           (String.concat " " arguments)
           base
           (Progress.failure_excerpt ~limit:(excerpt_limit ())
              ~stdout:result.stdout ~stderr:result.stderr));
    Progress.finish progress;
    result.stdout ^ result.stderr
  with error ->
    Progress.fail progress;
    raise error

let contains text fragment =
  let size = String.length fragment in
  let rec search position =
    position + size <= String.length text
    && (String.sub text position size = fragment || search (position + 1))
  in
  search 0

let manifest = ".x/fixtures/manifest.json"

type fixture = {
  name : string;
  path : string;
  revision : string;
  oracle : string;
  entrypoints : string list;
  includes : string list;
  coverage_roots : string list;
  flags : string list;
  notices : (string * string) list;
}

let fixtures_from_manifest () =
  let invalid name = fail ("invalid fixture manifest field: " ^ name) in
  let field object_ name =
    match Json.member object_ name with
    | Some value -> value
    | None -> invalid name
  in
  let text name = function Json.String s -> s | _ -> invalid name in
  try
    let root = Json.parse (read_file manifest) in
    if Json.integer (field root "schema") <> Some 1 then invalid "schema";
    match field root "fixtures" with
    | Json.Array (_ :: _ as fixtures) ->
        List.map
          (fun fixture ->
            let string name = text name (field fixture name) in
            let strings name =
              match field fixture name with
              | Json.Array values -> List.map (text name) values
              | _ -> invalid name
            in
            let notices =
              match field fixture "notices" with
              | Json.Object (_ :: _ as notices) ->
                  List.map (fun (path, hash) -> (path, text path hash)) notices
              | _ -> invalid "notices"
            in
            {
              name = string "name";
              path = string "path";
              revision = string "revision";
              oracle = string "oracle_version";
              entrypoints = strings "entrypoints";
              includes = strings "include";
              coverage_roots = strings "coverage_roots";
              flags = strings "flags";
              notices;
            })
          fixtures
    | _ -> invalid "fixtures"
  with
  | Json.Error { offset; message } ->
      fail (Printf.sprintf "%s at byte %d: %s" manifest offset message)
  | Json.Duplicate_member name -> fail ("duplicate fixture field: " ^ name)
  | Json.Resource_exhausted -> fail ("manifest exceeds JSON limits: " ^ manifest)

let rec files path =
  if path = ".x/fixtures" then []
  else if Sys.is_directory path then
    Sys.readdir path |> Array.to_list |> List.sort String.compare
    |> List.concat_map (fun name ->
           if List.mem name [ ".git"; "_build"; "__pycache__" ] then []
           else files (Filename.concat path name))
  else [ path ]

let with_extension extension path = Filename.remove_extension path ^ extension
let suffix extension path = Filename.check_suffix path extension

let implementation_roots =
  [ "lib"; "agda-oxcide"; ".x" ] |> List.filter Sys.file_exists

let check_fixtures () =
  let fixtures = fixtures_from_manifest () in
  List.iter
    (fun fixture ->
      let git arguments =
        run ([ "git"; "-C"; fixture.path ] @ arguments) |> String.trim
      in
      if git [ "rev-parse"; "HEAD" ] <> fixture.revision then
        fail ("fixture revision: " ^ fixture.name);
      let gitlink = run [ "git"; "ls-files"; "--stage"; "--"; fixture.path ] in
      if
        not
          (String.starts_with
             ~prefix:("160000 " ^ fixture.revision ^ " ")
             gitlink)
      then fail ("fixture gitlink: " ^ fixture.name);
      if git [ "diff"; "HEAD"; "--" ] <> "" then
        fail ("modified fixture: " ^ fixture.name);
      if git [ "ls-files"; "--others"; "--exclude-standard" ] <> "" then
        fail ("untracked fixture input: " ^ fixture.name);
      List.iter
        (fun (notice, hash) ->
          let output =
            run [ "sha256sum"; Filename.concat fixture.path notice ]
          in
          if not (String.starts_with ~prefix:(hash ^ " ") output) then
            fail ("fixture notice changed: " ^ notice))
        fixture.notices;
      List.iter
        (fun entrypoint ->
          if not (Sys.file_exists (Filename.concat fixture.path entrypoint))
          then fail ("missing entrypoint: " ^ entrypoint))
        fixture.entrypoints;
      List.iter
        (fun root ->
          let path = Filename.concat fixture.path root in
          if not (Sys.file_exists path && Sys.is_directory path) then
            fail ("missing compatibility root: " ^ path))
        fixture.coverage_roots;
      git [ "ls-files"; "-z"; "--"; "*.agda"; "*.lagda"; "*.lagda.*" ]
      |> String.split_on_char '\000'
      |> List.filter (fun path -> path <> "")
      |> List.iter (fun relative ->
             let source = Filename.concat fixture.path relative in
             if contains (read_file source) "SPDX-License-Identifier:" then
               if not (List.mem_assoc relative fixture.notices) then
                 fail ("unreviewed file-level license: " ^ source)))
    fixtures;
  List.length fixtures

let proof_targets () =
  let implementations =
    List.concat_map files implementation_roots
    |> List.filter (fun path ->
           suffix ".ml" path && not (suffix "_test.ml" path))
  in
  if implementations = [] then fail "no implementations discovered";
  List.map
    (fun implementation ->
      let specification = with_extension ".agda" implementation in
      if not (Sys.file_exists specification) then
        fail ("missing colocated proof: " ^ implementation);
      let basename =
        Filename.remove_extension (Filename.basename implementation)
      in
      let adjacent name =
        Filename.concat (Filename.dirname implementation) name
      in
      if
        (not (Sys.file_exists (adjacent (basename ^ "_test.ml"))))
        && not (Sys.file_exists (adjacent (basename ^ "_test.sh")))
      then fail ("missing module tests: " ^ implementation);
      if not (contains (read_file specification) "--safe") then
        fail ("specification does not declare --safe: " ^ specification);
      specification)
    implementations

(* A proof result is reused only when every input its invocation can read is
   unchanged: the resolved checker, the argument vector, and each Agda source
   under the include directory. A stamp is written only after Agda exits 0, so
   failed, interrupted, and unfinished checks always run again. *)
let proof_cache = ".tools/check_cache/agda"

let agda_source path =
  suffix ".agda" path || contains (Filename.basename path) ".lagda"

let resolve_program program =
  if String.contains program '/' then Some program
  else
    Option.value ~default:"" (Sys.getenv_opt "PATH")
    |> String.split_on_char ':'
    |> List.find_map (fun directory ->
           let candidate =
             Filename.concat (if directory = "" then "." else directory) program
           in
           if Sys.file_exists candidate && not (Sys.is_directory candidate) then
             Some candidate
           else None)

(* Read the sources visible through one include directory. Each call reads
   the files again, so a later call observes edits made in between. *)
let proof_inputs include_directory =
  files include_directory |> List.filter agda_source
  |> List.concat_map (fun path -> [ path; Digest.to_hex (Digest.file path) ])

let proof_key ~checker arguments inputs =
  Digest.to_hex
    (Digest.string
       (String.concat "\000"
          (("agx-proof-cache-v1" :: checker :: arguments) @ inputs)))

let proof_checker agda =
  match resolve_program agda with
  | Some path -> path ^ "\000" ^ Digest.to_hex (Digest.file path)
  | None -> fail ("Agda executable not found: " ^ agda)

let proof_workers () =
  match Sys.getenv_opt "AGX_PROOF_JOBS" with
  | None -> min 8 (Domain.recommended_domain_count ())
  | Some text -> (
      match int_of_string_opt text with
      | Some jobs when jobs >= 1 && jobs <= 16 -> jobs
      | _ -> fail "AGX_PROOF_JOBS must be between 1 and 16")

(* A native build that runs while the proofs are checked. Its streams go to
   retained logs; the native phase replays and follows them afterwards. *)
type background = {
  pid : int;
  arguments : string list;
  base : string;
  started : float;
  mutable status : Unix.process_status option;
}

let native_timeout = 5400.
let native_output_limit = 64 * 1024 * 1024

let start_background ~mode arguments =
  incr log_number;
  let directory = log_directory () in
  make_directory directory;
  let base = Printf.sprintf "%s/command_%04d" directory !log_number in
  let descriptors = ref [] in
  let open_file path flags =
    let descriptor = Unix.openfile path flags 0o600 in
    descriptors := descriptor :: !descriptors;
    descriptor
  in
  let pid =
    Fun.protect
      ~finally:(fun () -> List.iter Unix.close !descriptors)
      (fun () ->
        let input = open_file "/dev/null" [ Unix.O_RDONLY ] in
        let log suffix =
          open_file (base ^ suffix)
            [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ]
        in
        let stdout = log ".stdout.log" in
        let stderr = log ".stderr.log" in
        Unix.create_process_env (List.hd arguments) (Array.of_list arguments)
          (progress_environment ~mode)
          input stdout stderr)
  in
  { pid; arguments; base; started = Unix.gettimeofday (); status = None }

(* Interrupt the build so that Dune stops its own children, then reap it. *)
let stop_background background =
  if background.status = None then (
    (try Unix.kill background.pid Sys.sigint
     with Unix.Unix_error (Unix.ESRCH, _, _) -> ());
    let deadline = Unix.gettimeofday () +. 10. in
    let rec reap () =
      match Unix.waitpid [ Unix.WNOHANG ] background.pid with
      | 0, _ when Unix.gettimeofday () < deadline ->
          ignore (Unix.select [] [] [] 0.05);
          reap ()
      | 0, _ ->
          (try Unix.kill background.pid Sys.sigkill
           with Unix.Unix_error (Unix.ESRCH, _, _) -> ());
          ignore (Unix.waitpid [] background.pid)
      | _ -> ()
    in
    reap ();
    background.status <- Some (Unix.WEXITED 130))

let background_failure background =
  let read suffix = read_file (background.base ^ suffix) in
  fail
    (Printf.sprintf "%s failed; full logs: %s.*.log\n%s"
       (String.concat " " background.arguments)
       background.base
       (Progress.failure_excerpt ~limit:(excerpt_limit ())
          ~stdout:(read ".stdout.log") ~stderr:(read ".stderr.log")))

let check_proofs ?background ~mode progress agda =
  phase ~announce:true progress "Check specifications with Agda" (fun () ->
      let module Directories = Map.Make (String) in
      let targets = proof_targets () in
      let total = List.length targets in
      let checker = lazy (proof_checker agda) in
      let invocation path =
        [
          agda;
          "--no-libraries";
          "--ignore-interfaces";
          "--safe";
          "--without-K";
          "-i";
          Filename.dirname path;
          path;
        ]
      in
      let observed = Hashtbl.create 32 in
      let inputs directory =
        match Hashtbl.find_opt observed directory with
        | Some inputs -> inputs
        | None ->
            let inputs = proof_inputs directory in
            Hashtbl.add observed directory inputs;
            inputs
      in
      let stamp inputs path =
        Filename.concat proof_cache
          (proof_key ~checker:(Lazy.force checker)
             (List.tl (invocation path))
             inputs)
      in
      let unchanged, changed =
        if mode = Uncached then ([], targets)
        else
          List.partition
            (fun path ->
              let key = stamp (inputs (Filename.dirname path)) path in
              mode = Incremental && Sys.file_exists key)
            targets
      in
      (* Record a success only when the sources still match the inputs that
         were read before Agda started; an edit during the run is checked
         again next time. *)
      let passed = ref [] in
      let record () =
        let current = Hashtbl.create 32 in
        List.iter
          (fun path ->
            let directory = Filename.dirname path in
            let now =
              match Hashtbl.find_opt current directory with
              | Some inputs -> inputs
              | None ->
                  let inputs = proof_inputs directory in
                  Hashtbl.add current directory inputs;
                  inputs
            in
            if now = inputs directory then
              Out_channel.with_open_bin (stamp now path) ignore)
          !passed
      in
      let reused = List.length unchanged in
      let completed = ref reused in
      let pending =
        List.fold_right
          (fun path groups ->
            Directories.update (Filename.dirname path)
              (function
                | None -> Some [ path ] | Some paths -> Some (path :: paths))
              groups)
          changed Directories.empty
        |> Directories.bindings |> List.map snd
        |> List.sort (fun left right ->
               Int.compare (List.length right) (List.length left))
        |> List.to_seq |> Queue.of_seq
      in
      let workers = proof_workers () in
      let active = Hashtbl.create workers in
      let stop () =
        Hashtbl.iter
          (fun pid _ ->
            try Unix.kill pid Sys.sigkill
            with Unix.Unix_error (Unix.ESRCH, _, _) -> ())
          active;
        Hashtbl.iter (fun pid _ -> ignore (Unix.waitpid [] pid)) active
      in
      if mode <> Uncached && changed <> [] then make_directory proof_cache;
      let finish () =
        stop ();
        (* A stamp that cannot be written only means the proof runs again. *)
        if mode <> Uncached then try record () with Sys_error _ -> ()
      in
      Fun.protect ~finally:finish (fun () ->
          (* Check one source per directory at a time. Agda resolves local
             imports there and can write their interface files as well. *)
          while !completed < total do
            while
              Hashtbl.length active < workers && not (Queue.is_empty pending)
            do
              match Queue.take pending with
              | [] -> assert false
              | path :: rest ->
                  let arguments = invocation path in
                  let pid, log = spawn_logged (Array.of_list arguments) in
                  Hashtbl.add active pid (path, rest, arguments, log)
            done;
            let pid, status = Unix.waitpid [] (-1) in
            match background with
            | Some background when pid = background.pid ->
                (* The concurrent build ended first. Stop at once when it
                   failed; otherwise keep its status for the native phase. *)
                background.status <- Some status;
                if status <> Unix.WEXITED 0 then background_failure background
            | _ -> (
                match Hashtbl.find_opt active pid with
                | None -> ()
                | Some (path, rest, arguments, log) ->
                    Hashtbl.remove active pid;
                    ignore (command_output ~expected:0 arguments status log);
                    passed := path :: !passed;
                    incr completed;
                    Progress.update progress ~completed:!completed ~total
                      (Filename.basename path);
                    if rest <> [] then Queue.add rest pending)
          done);
      if reused = 0 then Printf.sprintf "%d safe specifications" total
      else Printf.sprintf "%d safe specifications · %d unchanged" total reused)

let check_licenses () =
  let metadata =
    run_stdout
      [
        "cargo";
        "metadata";
        "--manifest-path";
        "agda-oxcide/native/cranelift/Cargo.toml";
        "--locked";
        "--format-version";
        "1";
      ]
  in
  let notices = read_file "agda-oxcide/native/cranelift/notices.md" in
  match
    Cargo.check ~read:read_file
      ~files:(fun directory -> Sys.readdir directory |> Array.to_list)
      ~metadata ~notices
  with
  | Ok count -> count
  | Error message -> fail ("Cranelift license audit: " ^ message)

let check_toolchain progress =
  phase progress "Check toolchain and licenses" (fun () ->
      if not (contains (run [ "ocamlopt"; "-help" ]) "-extension-universe") then
        fail "native checks require OxCaml. Run nix run .#x -- setup.";
      let compiler = String.trim (run [ "ocamlopt"; "-version" ]) in
      let packages = check_licenses () in
      ignore
        (run
           [
             "cargo";
             "fmt";
             "--manifest-path";
             "agda-oxcide/native/cranelift/Cargo.toml";
             "--check";
           ]);
      Printf.sprintf "OxCaml %s · %d locked packages" compiler packages)

let native_build ~mode ~format =
  let flags =
    match mode with
    | Incremental -> []
    | Full -> [ "--force" ]
    | Uncached -> [ "--force"; "--cache=disabled" ]
  in
  [ "dune"; "build"; "--no-buffer" ]
  @ flags @ [ "@all"; "@runtest" ]
  @ if format then [ "@fmt" ] else []

(* Replay what the concurrent build has written so far, then follow it until
   it exits. The phase reports the build's own elapsed time. *)
let follow_native progress background =
  Progress.start ~since:background.started progress
    "Build and test native targets";
  let readers =
    List.map
      (fun (stream, suffix) ->
        ( stream,
          Unix.openfile (background.base ^ suffix) [ Unix.O_RDONLY ] 0,
          ref 0 ))
      [ (Exec.Stdout, ".stdout.log"); (Exec.Stderr, ".stderr.log") ]
  in
  let close () =
    List.iter (fun (_, descriptor, _) -> Unix.close descriptor) readers
  in
  let buffer = Bytes.create 65536 in
  let drain () =
    List.iter
      (fun (stream, descriptor, received) ->
        let rec read () =
          let length = Unix.read descriptor buffer 0 (Bytes.length buffer) in
          if length > 0 then (
            received := !received + length;
            if !received > native_output_limit then
              fail "native build output exceeded its capture limit";
            Progress.feed progress stream (Bytes.sub_string buffer 0 length);
            read ())
        in
        read ())
      readers
  in
  let rec wait () =
    drain ();
    match background.status with
    | Some status -> status
    | None -> (
        match Unix.waitpid [ Unix.WNOHANG ] background.pid with
        | 0, _ ->
            if Unix.gettimeofday () -. background.started >= native_timeout then (
              stop_background background;
              fail "native build timed out")
            else (
              ignore (Unix.select [] [] [] 0.02);
              wait ())
        | _, status ->
            background.status <- Some status;
            wait ())
  in
  match Fun.protect ~finally:close wait with
  | Unix.WEXITED 0 ->
      Progress.finish progress;
      read_file (background.base ^ ".stdout.log")
      ^ read_file (background.base ^ ".stderr.log")
  | _ -> background_failure background
  | exception error ->
      stop_background background;
      raise error

let check_native progress ~mode ~format =
  check_toolchain progress;
  let output =
    run_live ~mode progress "Build and test native targets"
      (native_build ~mode ~format)
  in
  native_cases := count_cases output

(* Phase 2: agx checks the same specifications that upstream Agda checks. Both
   results are required; neither replaces the other. *)
let check_self ~build =
  let agx = "_build/default/agda-oxcide/bin/agx.exe" in
  if build then ignore (run [ "dune"; "build"; "agda-oxcide/bin/agx.exe" ]);
  let specifications =
    List.concat_map files implementation_roots
    |> List.filter (fun path ->
           suffix ".ml" path && not (suffix "_test.ml" path))
    |> List.map (with_extension ".agda")
  in
  if specifications = [] then fail "no specifications discovered";
  (* One request: agx checks the files on every available domain and stops
     at the first that fails. *)
  ignore (run (agx :: "check" :: specifications));
  let owned = ".x/fixtures/owned" in
  List.iter
    (fun name -> ignore (run [ agx; "check"; Filename.concat owned name ]))
    [ "identity.agda"; "nat.agda"; "recursive_nat.agda"; "sort_shadow.agda" ];
  let rejected =
    run ~expected:1 [ agx; "check"; Filename.concat owned "wrong_type.agda" ]
  in
  if not (contains rejected "Bool !=< Nat") then
    fail "agx rejected the negative fixture for an unexpected reason";
  Printf.sprintf "%d specifications · expected rejection verified"
    (List.length specifications)

let check_oracle agda =
  let version = String.trim (run [ agda; "--numeric-version" ]) in
  List.iter
    (fun fixture ->
      if version <> fixture.oracle then
        fail ("oracle version mismatch for " ^ fixture.name);
      let includes =
        List.concat_map (fun path -> [ "-i"; path ]) fixture.includes
      in
      List.iter
        (fun entrypoint ->
          let target = Filename.concat fixture.path entrypoint in
          ignore
            (run
               ([ agda; "--no-libraries" ] @ fixture.flags @ includes
              @ [ target ]));
          Printf.printf
            "oracle: %s accepted (not an agx compatibility result)\n%!" target)
        fixture.entrypoints)
    (fixtures_from_manifest ());
  let owned = ".x/fixtures/owned" in
  ignore (run [ agda; "--no-libraries"; "-i"; owned; owned ^ "/identity.agda" ]);
  ignore (run [ agda; "--no-libraries"; "-i"; owned; owned ^ "/nat.agda" ]);
  ignore
    (run [ agda; "--no-libraries"; "-i"; owned; owned ^ "/recursive_nat.agda" ]);
  ignore
    (run [ agda; "--no-libraries"; "-i"; owned; owned ^ "/sort_shadow.agda" ]);
  let rejected =
    run ~expected:42
      [ agda; "--no-libraries"; "-i"; owned; owned ^ "/wrong_type.agda" ]
  in
  if not (contains rejected "Bool !=< Nat") then
    fail "unexpected negative fixture failure";
  print_endline
    "oracle: owned identity and naturals accepted; wrong_type rejected for the \
     expected reason"

let check_naming () =
  let valid name =
    name <> ""
    && String.for_all
         (function 'a' .. 'z' | '0' .. '9' | '_' | '.' -> true | _ -> false)
         name
  in
  List.concat_map files (implementation_roots @ [ ".x/fixtures/owned" ])
  |> List.iter (fun path ->
         if not (String.starts_with ~prefix:".x/fixtures/git/" path) then (
           let name = Filename.basename path in
           let directory = Filename.dirname path in
           if suffix ".snap" name && Filename.basename directory <> ".snap" then
             fail ("snapshot must be in .snap/: " ^ path);
           if
             (not (List.mem name [ "README.md"; "dune"; "dune-project" ]))
             && (not (suffix ".agdai" name))
             && (not
                   (directory = "agda-oxcide/native/cranelift"
                   && List.mem name [ "Cargo.toml"; "Cargo.lock" ]))
             && not (valid name)
           then fail ("unaligned filename: " ^ path)))

(* Dune files and dependency reports are read with the owned reader. A
   report that cannot be read fails the check: it is never treated as empty. *)
let parse_sexp ~what read text =
  try read text with
  | Sexp.Error { position; message } ->
      fail (Printf.sprintf "%s: %s at byte %d" what message position)
  | Sexp.Resource_exhausted -> fail (what ^ ": too deep or too large to read")

(* Libraries that ship with the compiler. Nothing else may come from outside
   the repository. *)
let bundled name = List.mem name [ "unix"; "runtime_events"; "threads.posix" ]

(* Pinned packages that tests alone may use; see
   .x/decisions/0107_test_only_dependencies.md. *)
let test_only name = List.mem name [ "qcheck-core" ]

(* The compiler's own parser is used by development tools that read OCaml. *)
let development_only name = name = "compiler-libs.common"

let under directory path =
  path = directory || String.starts_with ~prefix:(directory ^ "/") path

let development_path path =
  (not (List.mem ".." (String.split_on_char '/' path)))
  && List.exists
       (fun directory -> under directory path)
       [
         ".x";
         "lib/test";
         "lib/mutate";
         "lib/mirror";
         "lib/cover";
         "lib/bench";
         "lib/exec";
         "lib/snap";
       ]

let check_io_boundaries () =
  let root = "agda-oxcide/bin/agx.ml" in
  let handler = "agda-oxcide/bin/cli_io.ml" in
  let host_modules =
    [
      "Unix";
      "UnixLabels";
      "In_channel";
      "Out_channel";
      "Random";
      "Runtime_events";
      "Dynlink";
      "Scanf";
      "Gc";
    ]
  in
  let channels = [ "in_channel"; "out_channel"; "stdin"; "stdout"; "stderr" ] in
  let operations =
    [
      "open_in";
      "open_in_bin";
      "open_in_gen";
      "open_out";
      "open_out_bin";
      "open_out_gen";
      "close_in";
      "close_in_noerr";
      "close_out";
      "close_out_noerr";
      "input_char";
      "input_byte";
      "input_line";
      "input_binary_int";
      "input_value";
      "really_input";
      "really_input_string";
      "output_char";
      "output_byte";
      "output_string";
      "output_bytes";
      "output_substring";
      "output_binary_int";
      "output_value";
      "seek_in";
      "seek_out";
      "pos_in";
      "pos_out";
      "in_channel_length";
      "out_channel_length";
      "set_binary_mode_in";
      "set_binary_mode_out";
      "print_char";
      "print_string";
      "print_bytes";
      "print_int";
      "print_float";
      "print_endline";
      "print_newline";
      "prerr_char";
      "prerr_string";
      "prerr_bytes";
      "prerr_int";
      "prerr_float";
      "prerr_endline";
      "prerr_newline";
      "read_line";
      "read_int";
      "read_int_opt";
      "read_float";
      "read_float_opt";
      "at_exit";
      "exit";
      "flush";
      "flush_all";
    ]
  in
  let call_names = [ "input"; "output" ] in
  let compiler_primitives =
    [
      "%array_length";
      "%array_safe_get";
      "%array_safe_set";
      "%array_to_iarray";
      "%array_unsafe_get";
      "%box_int32";
      "%box_int64";
      "%caml_bytes_get32u";
      "%caml_bytes_get64u";
      "%caml_bytes_set32u";
      "%caml_bytes_set64u";
      "%caml_string_get32u";
      "%caml_string_get64u";
      "%makearray_dynamic";
      "%unbox_int32";
      "%unbox_int64";
    ]
  in
  let rec parts tail : Longident.t -> string list = function
    | Lident name -> name :: tail
    | Ldot (prefix, name) -> parts (name.txt :: tail) prefix.txt
    | Lapply _ -> []
  in
  let check path =
    let reject location name =
      let position = location.Location.loc_start in
      fail
        (Printf.sprintf "%s:%d:%d: %s belongs at the production I/O boundary"
           path position.pos_lnum
           (position.pos_cnum - position.pos_bol + 1)
           name)
    in
    let reference ?(module_reference = false) (id : Longident.t Location.loc) =
      let original = parts [] id.txt in
      let names, qualified =
        match original with
        | ("Stdlib" | "Stdlib_upstream_compatible") :: (_ :: _ as names) ->
            (names, true)
        | names -> (names, false)
      in
      let forbidden =
        match names with
        | "Effect" :: _ -> path <> handler
        | [ "Random"; "State"; operation ] when not module_reference ->
            operation = "make_self_init"
        | [ "Scanf"; ("sscanf" | "sscanf_format" | "format_from_string") ]
          when not module_reference ->
            false
        | name :: _ when List.mem name host_modules -> true
        | [
         ( "Sys" | "Printf" | "Format" | "Filename" | "Arg" | "Stdlib"
         | "Stdlib_upstream_compatible" );
        ] ->
            module_reference
        | "Sys" :: operation :: _ ->
            not
              (List.mem operation
                 [
                   "int_size";
                   "word_size";
                   "max_array_length";
                   "max_string_length";
                   "max_floatarray_length";
                   "big_endian";
                   "os_type";
                   "unix";
                   "win32";
                   "cygwin";
                   "backend_type";
                   "ocaml_version";
                   "opaque_identity";
                   "Break";
                   "sigkill";
                 ])
        | "Printf" :: operation :: _ ->
            List.mem operation
              [
                "printf";
                "eprintf";
                "fprintf";
                "kfprintf";
                "ifprintf";
                "ikfprintf";
              ]
        | "Format" :: operation :: _ ->
            List.mem operation
              [
                "printf";
                "eprintf";
                "std_formatter";
                "err_formatter";
                "get_std_formatter";
                "get_err_formatter";
              ]
            || String.starts_with ~prefix:"print_" operation
            || String.starts_with ~prefix:"set_formatter_" operation
            || String.starts_with ~prefix:"get_formatter_" operation
        | "Filename" :: operation :: _ ->
            List.mem operation
              [
                "temp_file";
                "open_temp_file";
                "get_temp_dir_name";
                "set_temp_dir_name";
                "temp_dir_name";
              ]
        | "Arg" :: operation :: _ ->
            List.mem operation
              [
                "parse";
                "parse_dynamic";
                "parse_and_expand";
                "read_arg";
                "read_arg0";
                "write_arg";
                "write_arg0";
                "usage";
                "current";
              ]
        | [ "Json_rpc" ] -> module_reference
        | [ "Json_rpc"; ("read_length" | "frame_header") ] -> true
        | [ name ] ->
            List.mem name channels || List.mem name operations
            || (qualified && List.mem name call_names)
        | _ -> false
      in
      if forbidden then reject id.loc (String.concat "." original)
    in
    let open Parsetree in
    let default = Ast_iterator.default_iterator in
    let visitor =
      {
        default with
        expr =
          (fun iterator expr ->
            (match expr.pexp_desc with
            | Pexp_ident id -> reference id
            | Pexp_apply
                ({ pexp_desc = Pexp_ident { txt = Lident name; loc }; _ }, _)
              when List.mem name call_names ->
                reject loc name
            | _ -> ());
            default.expr iterator expr);
        module_expr =
          (fun iterator expr ->
            (match expr.pmod_desc with
            | Pmod_ident id -> reference ~module_reference:true id
            | _ -> ());
            default.module_expr iterator expr);
        open_description =
          (fun iterator description ->
            reference ~module_reference:true description.popen_expr;
            default.open_description iterator description);
        typ =
          (fun iterator typ ->
            (match typ.ptyp_desc with
            | Ptyp_constr (id, _) -> reference id
            | _ -> ());
            default.typ iterator typ);
        type_extension =
          (fun iterator extension ->
            reference extension.ptyext_path;
            default.type_extension iterator extension);
        value_description =
          (fun iterator description ->
            List.iter
              (fun name ->
                if
                  not
                    (List.mem name compiler_primitives
                    || path = "agda-oxcide/native/cranelift.ml"
                       && name = "agx_cranelift_compile")
                then reject description.pval_loc ("external " ^ name))
              description.pval_prim;
            default.value_description iterator description);
      }
    in
    let check_retained_state structure =
      let roots =
        match path with
        | "agda-oxcide/semantics/elab/session.ml" -> [ "session" ]
        | "agda-oxcide/lsp/lsp.ml" -> [ "t" ]
        | "agda-oxcide/workspace/workspace.ml" -> [ "t"; "document" ]
        | _ -> []
      in
      if roots <> [] then (
        let declarations = Hashtbl.create 32 in
        List.iter
          (fun item ->
            match item.pstr_desc with
            | Pstr_type (_, types) ->
                List.iter
                  (fun decl ->
                    Hashtbl.replace declarations decl.ptype_name.txt decl)
                  types
            | _ -> ())
          structure;
        List.iter
          (fun root ->
            if not (Hashtbl.mem declarations root) then
              fail
                (Printf.sprintf
                   "%s: retained state %s is missing from the I/O audit" path
                   root);
            let visited = Hashtbl.create 16 in
            let visit iterator name =
              if not (Hashtbl.mem visited name) then (
                Hashtbl.add visited name ();
                Option.iter
                  (iterator.Ast_iterator.type_declaration iterator)
                  (Hashtbl.find_opt declarations name))
            in
            let callback location =
              let position = location.Location.loc_start in
              fail
                (Printf.sprintf
                   "%s:%d:%d: retained state %s cannot store a callback" path
                   position.pos_lnum
                   (position.pos_cnum - position.pos_bol + 1)
                   root)
            in
            let retained =
              {
                default with
                typ =
                  (fun iterator typ ->
                    (match typ.ptyp_desc with
                    | Ptyp_arrow _ -> callback typ.ptyp_loc
                    | Ptyp_constr ({ txt = Lident name; _ }, _) ->
                        visit iterator name
                    | Ptyp_constr
                        ( {
                            txt =
                              Ldot
                                (_, { txt = "loader" | "reader" | "console"; _ });
                            _;
                          },
                          _ ) ->
                        callback typ.ptyp_loc
                    | _ -> ());
                    default.typ iterator typ);
              }
            in
            visit retained root)
          roots)
    in
    let lexbuf = Lexing.from_string (read_file path) in
    Location.init lexbuf path;
    if suffix ".mli" path then
      visitor.signature visitor (Parse.interface lexbuf)
    else
      let structure = Parse.implementation lexbuf in
      visitor.structure visitor structure;
      check_retained_state structure
  in
  List.concat_map files [ "agda-oxcide"; "lib" ]
  |> List.iter (fun path ->
         if
           path <> root
           && (not (development_path path))
           && (suffix ".ml" path || suffix ".mli" path)
           && not (suffix "_test.ml" path || suffix "_test.mli" path)
         then check path)

let library_direction ~from ~dependency =
  let development = development_path from in
  let development_dependency = development_path dependency in
  (development || not development_dependency)
  && ((not (under "lib" from))
     || under "lib" dependency
     || (development && development_dependency))

let check_dependencies () =
  let declarations = ref [] in
  let current_path = ref "" in
  let open Sexp in
  let field key fields =
    List.find_map
      (function
        | Group [ Atom label; Atom value ] when label = key -> Some value
        | _ -> None)
      fields
  in
  let rec libraries = function
    | Group (Atom "library" :: fields) -> (
        match field "public_name" fields with
        | Some name ->
            declarations := (!current_path, name, true, fields) :: !declarations
        | None ->
            Option.iter
              (fun name ->
                declarations :=
                  (!current_path, name, false, fields) :: !declarations)
              (field "name" fields))
    | Group children -> List.iter libraries children
    | Atom _ -> ()
  in
  List.concat_map files implementation_roots
  |> List.filter (fun path -> Filename.basename path = "dune")
  |> List.iter (fun path ->
         current_path := path;
         List.iter libraries
           (parse_sexp ~what:path Sexp.parse_many (read_file path)));
  (* Dune reports same-directory private libraries as external dependencies.
     Resolve those names only in the directory that declares them. *)
  let owned_library ~test directory name =
    List.exists
      (fun (path, declared, public, _) ->
        let dependency = Filename.dirname path in
        declared = name
        && (public || directory = dependency)
        && (test || library_direction ~from:directory ~dependency))
      !declarations
  in
  List.iter
    (fun (path, name, _, fields) ->
      List.iter
        (function
          | Group (Atom "libraries" :: dependencies) ->
              List.iter
                (function
                  | Atom dependency
                    when bundled dependency
                         || owned_library ~test:false (Filename.dirname path)
                              dependency
                         || development_path path
                            && development_only dependency ->
                      ()
                  | Atom dependency ->
                      fail
                        (Printf.sprintf
                           "forbidden library direction: %s -> %s (%s)" name
                           dependency path)
                  | _ -> fail ("unsupported library dependency form: " ^ path))
                dependencies
          | _ -> ())
        fields)
    !declarations;
  let report =
    run [ "dune"; "describe"; "external-lib-deps" ]
    |> parse_sexp ~what:"dependency report" Sexp.parse
  in
  let seen = ref 0 in
  let rec inspect ~test ~directory = function
    | Group [ Atom "tests"; body ] -> inspect ~test:true ~directory body
    | Group [ Atom "external_deps"; Group dependencies ] ->
        incr seen;
        List.iter
          (function
            | Group [ Atom name; Atom "required" ]
              when bundled name
                   || owned_library ~test directory name
                   || (test && test_only name)
                   || (development_path directory && development_only name) ->
                ()
            | Group (Atom name :: _) ->
                fail ("forbidden external OCaml dependency: " ^ name)
            | _ -> fail "invalid external dependency entry")
          dependencies
    | Group (Atom "external_deps" :: _) ->
        fail "invalid external dependency report"
    | Group [ Atom "internal_deps"; Group dependencies ] ->
        List.iter
          (function
            | Group [ Atom name; Atom "required" ]
              when owned_library ~test directory name ->
                ()
            | Group (Atom name :: _) ->
                fail
                  (Printf.sprintf "forbidden internal OCaml dependency: %s (%s)"
                     name directory)
            | _ -> fail "invalid internal dependency entry")
          dependencies
    | Group (Atom "internal_deps" :: _) ->
        fail "invalid internal dependency report"
    | Group children ->
        let directory =
          children
          |> List.find_map (function
               | Group [ Atom "source_dir"; Atom path ] -> Some path
               | _ -> None)
          |> Option.value ~default:directory
        in
        List.iter (inspect ~test ~directory) children
    | Atom _ -> ()
  in
  inspect ~test:false ~directory:"." report;
  if !seen = 0 then
    fail "dependency report contained no dependency declarations"

(* Run the full native build while the remaining audits and the Agda proofs
   use the time that the build spends compiling and testing. The dependency
   audit runs first because it asks Dune for a report and Dune serializes
   access to the build directory. *)
let check_all ~mode progress agda =
  let native = ref None in
  Fun.protect
    ~finally:(fun () -> Option.iter stop_background !native)
    (fun () ->
      phase ~announce:true progress "Audit workspace inputs" (fun () ->
          check_dependencies ();
          native :=
            Some (start_background ~mode (native_build ~mode ~format:true));
          check_naming ();
          check_io_boundaries ();
          Printf.sprintf "%d pinned fixtures" (check_fixtures ()));
      let background = Option.get !native in
      check_toolchain progress;
      check_proofs ~background ~mode progress agda;
      native_cases := count_cases (follow_native progress background))

let usage =
  "Usage: verify \
   <all|native|proofs|self|fixtures|oracle|naming|dependencies|io-boundaries|licenses> \
   [--agda PATH]\n\
   all, native, and proofs also accept [--full] [--no-cache]."

let record_verification () =
  let sources = List.concat_map files implementation_roots in
  let implementations =
    List.filter
      (fun path -> suffix ".ml" path && not (suffix "_test.ml" path))
      sources
  in
  let count = List.length implementations in
  let tests =
    List.filter
      (fun path ->
        Sys.file_exists (with_extension "_test.ml" path)
        || Sys.file_exists (Filename.remove_extension path ^ "_test.sh"))
      implementations
    |> List.length
  in
  let hashed =
    List.filter
      (fun path ->
        List.exists
          (fun ext -> suffix ext path)
          [ ".ml"; ".mli"; ".agda"; ".rs"; ".c"; ".snap" ])
      sources
  in
  let source_hashes = run ("sha256sum" :: hashed) in
  let time = Unix.gmtime (Unix.gettimeofday ()) in
  let date =
    Printf.sprintf "%04d-%02d-%02dT%02d:%02d:%02dZ" (time.tm_year + 1900)
      (time.tm_mon + 1) time.tm_mday time.tm_hour time.tm_min time.tm_sec
  in
  let report =
    Json.object_
      [
        ("schema", Json.int 1);
        ("date", Json.string date);
        ( "revision",
          Json.string (String.trim (run [ "git"; "rev-parse"; "HEAD" ])) );
        ( "dirty",
          Json.bool (String.trim (run [ "git"; "status"; "--porcelain" ]) <> "")
        );
        ("modules", Json.int count);
        ("specifications", Json.int count);
        ("tested_modules", Json.int tests);
        ("native_cases", Json.int !native_cases);
        ("line_coverage", Json.null);
        ("branch_coverage", Json.null);
        ("native_refinement", Json.string "open");
        ("source_hashes", Json.string source_hashes);
      ]
  in
  make_directory ".tools/check_logs";
  Out_channel.with_open_bin ".tools/check_logs/verification.json"
    (fun channel -> output_string channel (Json.render report))

let print_logs () = Printf.printf "Logs  %s/\n%!" (log_directory ())

let parse_invocation () =
  match Array.to_list Sys.argv with
  | _ :: action :: arguments ->
      let supports_mode = List.mem action [ "all"; "native"; "proofs" ] in
      let rec options agda mode = function
        | [] -> Some (action, agda, mode)
        | "--agda" :: path :: rest -> options path mode rest
        | "--full" :: rest when supports_mode ->
            options agda (if mode = Uncached then Uncached else Full) rest
        | "--no-cache" :: rest when supports_mode -> options agda Uncached rest
        | _ -> None
      in
      options "agda" Incremental arguments
  | _ -> None

let main () =
  let action, agda, mode =
    Option.value ~default:("invalid", "agda", Incremental) (parse_invocation ())
  in
  let progress = make_progress () in
  match action with
  | "--help" | "help" ->
      print_endline usage;
      0
  | "all" ->
      check_all ~mode progress agda;
      phase progress "Check specifications with agx" (fun () ->
          check_self ~build:false);
      if mode <> Incremental then record_verification ();
      print_logs ();
      0
  | "native" ->
      check_native progress ~mode ~format:false;
      print_logs ();
      0
  | "proofs" ->
      check_proofs ~mode progress agda;
      print_logs ();
      0
  | "self" ->
      phase ~announce:true progress "Check specifications with agx" (fun () ->
          check_self ~build:true);
      print_logs ();
      0
  | "fixtures" ->
      phase progress "Check fixture revisions and notices" (fun () ->
          Printf.sprintf "%d pinned fixtures" (check_fixtures ()));
      0
  | "oracle" ->
      check_oracle agda;
      0
  | "naming" ->
      phase progress "Check authored filenames" (fun () ->
          check_naming ();
          "");
      0
  | "dependencies" ->
      phase progress "Check dependency boundaries" (fun () ->
          check_dependencies ();
          "");
      0
  | "io-boundaries" ->
      phase progress "Check production I/O boundaries" (fun () ->
          check_io_boundaries ();
          "");
      0
  | "licenses" ->
      phase progress "Check crate licenses" (fun () ->
          Printf.sprintf "%d locked packages" (check_licenses ()));
      0
  | _ ->
      prerr_endline usage;
      2

let () =
  let code =
    try main () with
    | Failed message | Sys_error message ->
        prerr_endline ("check failed: " ^ message);
        1
    | Unix.Unix_error (error, operation, path) ->
        Printf.eprintf "check failed: %s %s: %s\n" operation path
          (Unix.error_message error);
        1
  in
  exit code
