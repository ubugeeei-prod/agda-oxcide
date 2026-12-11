(* Development tasks use only the bundled standard library. Argument vectors
   cross process boundaries directly; no command is interpreted by a shell. *)

exception Child_failed of int

let dry_run = ref false
let system_environment = ref false
let capture_snapshots = ref false

let output_mode =
  ref
    (if Sys.getenv_opt "AGX_DEV_OUTPUT" = Some "compact" then "compact"
     else "rich")

let color_mode =
  ref
    (match Sys.getenv_opt "AGX_DEV_COLOR" with
    | Some (("always" | "never") as color) -> color
    | _ -> "auto")

let heading text =
  let color =
    !color_mode = "always"
    || !color_mode = "auto" && Unix.isatty Unix.stdout
       && Sys.getenv_opt "NO_COLOR" = None
       && Sys.getenv_opt "TERM" <> Some "dumb"
  in
  Printf.printf "%s\n%!"
    (if color then "\027[1;34m" ^ text ^ "\027[0m" else text)

let child_environment () =
  (* Keep Cargo's cache outside Dune's cleaned action directories without
     mutating the environment of this process. *)
  let prefix = "AGX_CARGO_TARGET_DIR=" in
  let cache = Filename.concat (Sys.getcwd ()) ".tools/cranelift" in
  let retained =
    Unix.environment () |> Array.to_list
    |> List.filter (fun entry ->
           (not (String.starts_with ~prefix entry))
           && not (String.starts_with ~prefix:"AGX_DEV_OUTPUT=" entry))
    |> List.filter (fun entry ->
           (not (String.starts_with ~prefix:"AGX_DEV_COLOR=" entry))
           && not (String.starts_with ~prefix:"AGX_SNAP_DIR=" entry))
  in
  let environment =
    (prefix ^ cache)
    :: ("AGX_DEV_OUTPUT=" ^ !output_mode)
    :: ("AGX_DEV_COLOR=" ^ !color_mode)
    :: retained
  in
  let environment =
    if !capture_snapshots then
      ("AGX_SNAP_DIR=" ^ Filename.concat (Sys.getcwd ()) ".tools/snap")
      :: environment
    else environment
  in
  Array.of_list environment

let execute arguments =
  match arguments with
  | [] -> invalid_arg "x: empty command"
  | program :: _ ->
      if !dry_run then (
        print_endline
          (String.concat " " (List.map (Printf.sprintf "%S") arguments));
        Unix.WEXITED 0)
      else
        let process =
          Unix.create_process_env program (Array.of_list arguments)
            (child_environment ()) Unix.stdin Unix.stdout Unix.stderr
        in
        snd (Unix.waitpid [] process)

let run arguments =
  match execute arguments with
  | Unix.WEXITED 0 -> ()
  | Unix.WEXITED code -> raise (Child_failed code)
  | Unix.WSIGNALED signal | Unix.WSTOPPED signal ->
      Printf.eprintf "x: child terminated by signal %d\n" signal;
      raise (Child_failed 1)

let opam arguments = run ([ "opam"; "exec"; "--switch=."; "--" ] @ arguments)
let build targets = opam ([ "dune"; "build" ] @ targets)
let verifier = "_build/default/.x/verify/verify.exe"
let benchmark = "_build/default/.x/bench/bench.exe"
let mutator = "_build/default/.x/mutate/mutate_run.exe"
let coverage = "_build/default/.x/cover/cover_run.exe"
let snapshots = "_build/default/.x/snap/snap_run.exe"

let verify action arguments =
  if not !dry_run then heading "▶ Prepare verification runner";
  let cache =
    if List.mem "--no-cache" arguments then [ "--cache=disabled" ] else []
  in
  build (cache @ [ ".x/verify/verify.exe" ]);
  opam (verifier :: action :: arguments)

let toolchain () =
  run
    [
      "opam";
      "list";
      "--switch=.";
      "--installed";
      "--columns=name,version";
      "oxcaml-compiler";
      "dune";
      "ocamlformat";
    ];
  run [ "agda"; "--version" ]

let setup () =
  run [ "git"; "submodule"; "update"; "--init" ];
  (match execute [ "opam"; "switch"; "list"; "--short" ] with
  | Unix.WEXITED 0 -> ()
  | _ -> run [ "opam"; "init"; "--bare"; "--no-setup"; "--yes" ]);
  if !dry_run || not (Sys.file_exists "_opam/.opam-switch/switch-config") then
    run
      [
        "opam";
        "switch";
        "create";
        ".";
        "--yes";
        "--no-switch";
        "--assume-depexts";
        "--packages=oxcaml-compiler.5.4.0-ox9";
        "--repos=ox=git+https://github.com/oxcaml/opam-repository.git,default";
      ];
  run
    [
      "opam";
      "install";
      "--switch=.";
      "--yes";
      "--assume-depexts";
      "oxcaml-compiler.5.4.0-ox9";
      "dune.3.22.2+ox";
      "ocamlformat.0.29.0+ox";
      "qcheck-core.0.91";
    ];
  build [ ".x/x.exe" ];
  toolchain ()

let usage =
  "Usage: x [--system] [--plan] [--output rich|compact] [--color \
   auto|always|never] \
   <setup|build|test|check|fmt|fmt-check|oracle|corpus|toolchain|bench|bench-agda|profile|benchmark|dashboard|mutate|cover|snap>\n\
   Benchmark, profile, corpus, mutate, cover, and snapshot arguments are \
   forwarded unchanged.\n\
   check and test accept --full to rerun verification and --no-cache to also \
   bypass cached proofs and Dune's shared build cache.\n\
   --plan prints argument vectors without executing commands.\n\
   --system uses the current environment without invoking Nix."

let valid = function
  | [
      ( "setup" | "build" | "fmt" | "fmt-check" | "oracle" | "toolchain"
      | "dashboard" );
    ] ->
      true
  | ("check" | "test") :: flags ->
      List.for_all
        (function "--full" | "--no-cache" -> true | _ -> false)
        flags
  | ("bench" | "bench-agda" | "profile" | "corpus") :: _ -> true
  | ("snap" | "cover") :: _ -> true
  | "mutate" :: _ :: _ -> true
  | [ "benchmark" ] | [ "benchmark"; _ ] -> true
  | _ -> false

let on_path program =
  let directories =
    match Sys.getenv_opt "PATH" with
    | None -> []
    | Some paths -> String.split_on_char ':' paths
  in
  List.exists
    (fun directory ->
      let file =
        Filename.concat (if directory = "" then "." else directory) program
      in
      try
        Unix.access file [ Unix.X_OK ];
        not (Sys.is_directory file)
      with Unix.Unix_error _ | Sys_error _ -> false)
    directories

let enter_environment arguments =
  if
    (not !dry_run) && (not !system_environment)
    && Sys.getenv_opt "AGX_DEV_SHELL" <> Some "1"
    && on_path "nix"
  then
    let executable =
      if Filename.is_relative Sys.executable_name then
        Filename.concat (Sys.getcwd ()) Sys.executable_name
      else Sys.executable_name
    in
    Unix.execvp "nix"
      (Array.of_list
         ([ "nix"; "develop"; "--command"; executable ] @ arguments))

let dispatch = function
  | [ "setup" ] -> setup ()
  | [ "toolchain" ] -> toolchain ()
  | [ "build" ] -> build [ "--profile"; "dev"; "@all" ]
  | "test" :: arguments -> verify "native" arguments
  | "check" :: arguments -> verify "all" arguments
  | [ "fmt" ] -> opam [ "dune"; "fmt" ]
  | [ "fmt-check" ] -> build [ "@fmt" ]
  | [ "oracle" ] -> verify "oracle" []
  | "corpus" :: arguments ->
      build
        [ "--profile"; "dev"; "agda-oxcide/bin/agx.exe"; ".x/bench/bench.exe" ];
      opam
        (benchmark :: "corpus" :: "_build/default/agda-oxcide/bin/agx.exe"
       :: arguments)
  | [ "dashboard" ] ->
      build [ ".x/bench/bench.exe" ];
      opam
        [
          benchmark;
          "dashboard";
          ".tools/check_logs/verification.json";
          ".x/bench/history/2026_12_10_dependent_and_record_coverage/results.json";
          ".x/bench/history/2026_12_10_full_context/before.csv";
          ".x/bench/history/2026_12_10_full_context/after.csv";
          ".x/bench/dashboard.svg";
        ]
  | (("bench" | "bench-agda" | "profile") as action) :: arguments ->
      build [ "--profile"; "release"; ".x/bench/bench.exe" ];
      opam (benchmark :: action :: arguments)
  | "mutate" :: arguments ->
      build [ ".x/mutate/mutate_run.exe" ];
      opam (mutator :: arguments)
  | "cover" :: arguments ->
      build [ ".x/cover/cover_run.exe" ];
      opam (coverage :: arguments)
  | "snap" :: "test" :: targets ->
      if not (List.for_all (String.starts_with ~prefix:"@") targets) then
        invalid_arg "x snap test: expected Dune aliases beginning with @";
      capture_snapshots := true;
      if targets = [] then verify "native" [ "--full" ]
      else build ("--force" :: targets)
  | "snap" :: arguments ->
      build [ ".x/snap/snap_run.exe" ];
      opam (snapshots :: arguments)
  | ([ "benchmark" ] | [ "benchmark"; _ ]) as arguments ->
      let output =
        match arguments with
        | [ _; output ] -> output
        | _ -> ".tools/benchmarks"
      in
      build
        [
          "--profile";
          "release";
          "agda-oxcide/bin/agx.exe";
          ".x/bench/bench.exe";
        ];
      run
        [
          "node";
          ".x/bench/collect.mjs";
          "_build/default/agda-oxcide/bin/agx.exe";
          benchmark;
          output;
        ]
  | _ -> invalid_arg "x: invalid task"

let main () =
  let arguments = List.tl (Array.to_list Sys.argv) in
  let rec options = function
    | "--plan" :: rest ->
        dry_run := true;
        options rest
    | "--system" :: rest ->
        system_environment := true;
        options rest
    | "--output" :: (("rich" | "compact") as mode) :: rest ->
        output_mode := mode;
        options rest
    | "--color" :: (("auto" | "always" | "never") as color) :: rest ->
        color_mode := color;
        options rest
    | rest -> rest
  in
  let arguments = options arguments in
  match arguments with
  | [] | [ "--help" ] | [ "help" ] ->
      print_endline usage;
      0
  | arguments when valid arguments ->
      if not (Sys.file_exists "dune-workspace") then
        failwith "run x from the repository root";
      enter_environment arguments;
      dispatch arguments;
      0
  | _ ->
      prerr_endline usage;
      2

let () =
  let code =
    try main () with
    | Child_failed code -> code
    | Failure message | Sys_error message ->
        prerr_endline ("x: " ^ message);
        1
    | Unix.Unix_error (error, operation, path) ->
        Printf.eprintf "x: %s %s: %s\n" operation path
          (Unix.error_message error);
        1
  in
  exit code
