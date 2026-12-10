(* Developer orchestration only. None of these processes are part of agx's
   compiler pipeline or distributed runtime. Arguments never pass through a shell. *)

exception Failed of string

let fail message = raise (Failed message)
let log_number = ref 0
let native_cases = ref 0

let excerpt_limit () =
  if Sys.getenv_opt "AGX_DEV_OUTPUT" = Some "compact" then 1600 else 8000

let print_detail text =
  if Sys.getenv_opt "AGX_DEV_OUTPUT" <> Some "compact" then print_string text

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

let run_status arguments =
  incr log_number;
  let directory = Printf.sprintf ".tools/check_logs/%d" (Unix.getpid ()) in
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
  let _, status = Unix.waitpid [] process in
  (status, path)

let run ?(expected = 0) arguments =
  let status, path = run_status (Array.of_list arguments) in
  let output = read_file path in
  match status with
  | Unix.WEXITED code when code = expected -> output
  | _ ->
      let tail = max 0 (String.length output - excerpt_limit ()) in
      fail
        (Printf.sprintf "%s failed; expected exit %d; full log: %s\n%s"
           (String.concat " " arguments)
           expected path
           (String.sub output tail (String.length output - tail)))

(* Machine-readable output must never include progress messages from stderr.
   Keep both streams as evidence, including failed and cold-cache requests. *)
let run_stdout arguments =
  let result = Exec.run ~timeout:300. ~max_output:8_388_608 arguments in
  incr log_number;
  let directory = Printf.sprintf ".tools/check_logs/%d" (Unix.getpid ()) in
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
           base result.stderr)

let run_live progress label arguments =
  Progress.start progress label;
  let environment =
    Unix.environment () |> Array.to_list
    |> List.filter (fun entry ->
           not (String.starts_with ~prefix:"AGX_TEST_PROGRESS=" entry))
    |> fun entries -> Array.of_list ("AGX_TEST_PROGRESS=1" :: entries)
  in
  try
    let result =
      Exec.run ~environment ~timeout:5400.
        ~max_output:(64 * 1024 * 1024)
        ~on_output:(Progress.feed progress) arguments
    in
    incr log_number;
    let directory = Printf.sprintf ".tools/check_logs/%d" (Unix.getpid ()) in
    make_directory directory;
    let base = Printf.sprintf "%s/command_%04d" directory !log_number in
    List.iter
      (fun (suffix, text) ->
        Out_channel.with_open_bin (base ^ suffix) (fun channel ->
            output_string channel text))
      [ (".stdout.log", result.stdout); (".stderr.log", result.stderr) ];
    (if result.status <> Exec.Exited 0 then
       let output = result.stdout ^ result.stderr in
       let start = max 0 (String.length output - excerpt_limit ()) in
       fail
         (Printf.sprintf "%s failed; full logs: %s.*.log\n%s"
            (String.concat " " arguments)
            base
            (String.sub output start (String.length output - start))));
    Progress.finish progress;
    result.stdout ^ result.stderr
  with error ->
    Progress.fail progress;
    raise error

let lines text =
  String.split_on_char '\n' text |> List.filter (fun line -> line <> "")

let contains text fragment =
  let size = String.length fragment in
  let rec search position =
    position + size <= String.length text
    && (String.sub text position size = fragment || search (position + 1))
  in
  search 0

let manifest = ".x/fixtures/manifest.json"
let jq expression = lines (run [ "jq"; "-r"; expression; manifest ])

type fixture = {
  name : string;
  path : string;
  revision : string;
  oracle : string;
  entrypoints : string list;
  includes : string list;
  flags : string list;
  notices : (string * string) list;
}

let fixtures_from_manifest () =
  ignore
    (run [ "jq"; "-e"; ".schema == 1 and (.fixtures | length > 0)"; manifest ]);
  let count =
    int_of_string
      (run [ "jq"; "-r"; ".fixtures | length"; manifest ] |> String.trim)
  in
  List.init count (fun index ->
      let prefix = Printf.sprintf ".fixtures[%d]" index in
      let fields suffix = jq (prefix ^ suffix) in
      let field suffix =
        match fields suffix with
        | [ value ] -> value
        | _ -> fail ("invalid fixture field: " ^ prefix ^ suffix)
      in
      let notices =
        fields ".notices | to_entries[] | [.key, .value] | @tsv"
        |> List.map (fun row ->
               match String.split_on_char '\t' row with
               | [ path; hash ] -> (path, hash)
               | _ -> fail "invalid notice entry")
      in
      {
        name = field ".name";
        path = field ".path";
        revision = field ".revision";
        oracle = field ".oracle_version";
        entrypoints = fields ".entrypoints[]";
        includes = fields ".include[]";
        flags = fields ".flags[]? // empty";
        notices;
      })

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
      files fixture.path
      |> List.filter (suffix ".agda")
      |> List.iter (fun source ->
             if contains (read_file source) "SPDX-License-Identifier:" then
               let relative =
                 String.sub source
                   (String.length fixture.path + 1)
                   (String.length source - String.length fixture.path - 1)
               in
               if not (List.mem_assoc relative fixture.notices) then
                 fail ("unreviewed file-level license: " ^ source));
      Printf.printf "fixtures: %s revision and notices verified\n%!"
        fixture.name)
    (fixtures_from_manifest ())

let check_proofs agda =
  let implementations =
    List.concat_map files implementation_roots
    |> List.filter (fun path ->
           suffix ".ml" path && not (suffix "_test.ml" path))
  in
  if implementations = [] then fail "no implementations discovered";
  List.iter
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
      print_detail
        (run
           [
             agda;
             "--no-libraries";
             "--ignore-interfaces";
             "--safe";
             "--without-K";
             "-i";
             Filename.dirname specification;
             specification;
           ]);
      flush stdout)
    implementations;
  Printf.printf
    "proofs: %d safe specifications checked; refinement claims remain scoped\n\
     %!"
    (List.length implementations)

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
  | Ok count ->
      Printf.printf
        "licenses: %d locked packages and retained source grants verified\n%!"
        count
  | Error message -> fail ("Cranelift license audit: " ^ message)

let check_native () =
  let mode =
    if Sys.getenv_opt "AGX_DEV_OUTPUT" = Some "compact" then Progress.Compact
    else Rich
  in
  let progress =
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
  in
  if not (contains (run [ "ocamlopt"; "-help" ]) "-extension-universe") then
    fail "native checks require OxCaml. Run nix run .#x -- setup.";
  Printf.printf "OxCaml %s%!" (run [ "ocamlopt"; "-version" ]);
  check_licenses ();
  print_string
    (run
       [
         "cargo";
         "fmt";
         "--manifest-path";
         "agda-oxcide/native/cranelift/Cargo.toml";
         "--check";
       ]);
  ignore
    (run_live progress "Build native executables"
       [ "dune"; "build"; "--no-buffer"; "@all" ]);
  let native =
    run_live progress "Run behavior tests"
      [ "dune"; "runtest"; "--no-buffer"; "--force" ]
  in
  let tests =
    Filename.concat (Filename.dirname Sys.executable_name) "verify_test.exe"
  in
  let verifier =
    run_live progress "Verify development workflows"
      [ tests; Sys.executable_name ]
  in
  native_cases := count_cases native + count_cases verifier;
  Printf.printf "logs: .tools/check_logs/%d/\n%!" (Unix.getpid ());
  flush stdout

(* Phase 2: agx checks the same specifications that upstream Agda checks. Both
   results are required; neither replaces the other. *)
let check_self () =
  let agx = "_build/default/agda-oxcide/bin/agx.exe" in
  print_string (run [ "dune"; "build"; "agda-oxcide/bin/agx.exe" ]);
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
  Printf.printf
    "self: %d specifications checked by agx; wrong_type rejected for the \
     oracle's reason\n\
     %!"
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
         if not (String.starts_with ~prefix:".x/fixtures/git/" path) then
           let name = Filename.basename path in
           if
             (not (List.mem name [ "README.md"; "dune"; "dune-project" ]))
             && (not (suffix ".agdai" name))
             && (not
                   (Filename.dirname path = "agda-oxcide/native/cranelift"
                   && List.mem name [ "Cargo.toml"; "Cargo.lock" ]))
             && not (valid name)
           then fail ("unaligned filename: " ^ path));
  print_endline "naming: authored filenames aligned"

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

(* Compiler libraries that ship with the compiler, for development tools under
   .x/ that read OCaml source. *)
let development_only name = List.mem name [ "compiler-libs.common" ]

let check_dependencies () =
  let public_names = ref [] in
  let declarations = ref [] in
  let current_path = ref "" in
  let open Sexp in
  let rec libraries = function
    | Group (Atom "library" :: fields) ->
        List.iter
          (function
            | Group [ Atom "public_name"; Atom name ] ->
                public_names := name :: !public_names;
                declarations := (!current_path, name, fields) :: !declarations
            | _ -> ())
          fields
    | Group children -> List.iter libraries children
    | Atom _ -> ()
  in
  List.concat_map files implementation_roots
  |> List.filter (fun path -> Filename.basename path = "dune")
  |> List.iter (fun path ->
         current_path := path;
         List.iter libraries
           (parse_sexp ~what:path Sexp.parse_many (read_file path)));
  let general =
    List.filter_map
      (fun (path, name, _) ->
        if String.starts_with ~prefix:"lib/" path then Some name else None)
      !declarations
  in
  let production =
    List.filter_map
      (fun (path, name, _) ->
        if String.starts_with ~prefix:".x/" path then None else Some name)
      !declarations
  in
  List.iter
    (fun (path, name, fields) ->
      let allowed =
        if String.starts_with ~prefix:"lib/" path then general
        else if String.starts_with ~prefix:"agda-oxcide/" path then production
        else !public_names
      in
      List.iter
        (function
          | Group (Atom "libraries" :: dependencies) ->
              List.iter
                (function
                  | Atom dependency
                    when bundled dependency
                         || List.mem dependency allowed
                         || String.starts_with ~prefix:".x/" path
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
  let rec inspect ~test ~development = function
    | Group [ Atom "tests"; body ] -> inspect ~test:true ~development body
    | Group [ Atom "external_deps"; Group dependencies ] ->
        incr seen;
        List.iter
          (function
            | Group [ Atom name; Atom "required" ]
              when bundled name
                   || List.mem name !public_names
                   || (test && test_only name)
                   || (development && development_only name) ->
                ()
            | Group (Atom name :: _) ->
                fail ("forbidden external OCaml dependency: " ^ name)
            | _ -> fail "invalid external dependency entry")
          dependencies
    | Group (Atom "external_deps" :: _) ->
        fail "invalid external dependency report"
    | Group children ->
        let development =
          development
          || List.exists
               (function
                 | Group [ Atom "source_dir"; Atom directory ] ->
                     directory = ".x"
                     || String.starts_with ~prefix:".x/" directory
                 | _ -> false)
               children
        in
        List.iter (inspect ~test ~development) children
    | Atom _ -> ()
  in
  inspect ~test:false ~development:false report;
  if !seen = 0 then
    fail "dependency report contained no dependency declarations";
  print_endline
    "dependencies: only bundled runtime libraries, repository-owned OCaml \
     libraries, test-only pins in tests, and compiler libraries in development \
     tools"

let usage =
  "Usage: verify \
   <all|native|proofs|self|fixtures|oracle|naming|dependencies|licenses> \
   [--agda PATH]"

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
          [ ".ml"; ".mli"; ".agda"; ".rs"; ".c" ])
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
    (fun channel -> output_string channel (Json.render report));
  print_endline "verification: retained source hashes and coverage metadata"

let main () =
  let action, agda =
    match Array.to_list Sys.argv with
    | [ _; action ] -> (action, "agda")
    | [ _; action; "--agda"; path ] -> (action, path)
    | _ -> ("invalid", "agda")
  in
  match action with
  | "--help" | "help" ->
      print_endline usage;
      0
  | "all" ->
      check_naming ();
      check_dependencies ();
      check_fixtures ();
      check_proofs agda;
      check_native ();
      check_self ();
      record_verification ();
      0
  | "native" ->
      check_native ();
      0
  | "proofs" ->
      check_proofs agda;
      0
  | "self" ->
      check_self ();
      0
  | "fixtures" ->
      check_fixtures ();
      0
  | "oracle" ->
      check_oracle agda;
      0
  | "naming" ->
      check_naming ();
      0
  | "dependencies" ->
      check_dependencies ();
      0
  | "licenses" ->
      check_licenses ();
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
