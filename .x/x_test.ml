open Test_support

let executable = Filename.concat (Sys.getcwd ()) "x.exe"

let mock_child () =
  match (Sys.getenv_opt "AGX_X_MOCK", Filename.basename Sys.argv.(0)) with
  | Some "1", ("opam" | "agda") ->
      Array.iter print_endline Sys.argv;
      Printf.printf "cargo-cache=%s\n"
        (Option.value ~default:"missing"
           (Sys.getenv_opt "AGX_CARGO_TARGET_DIR"));
      exit 0
  | _ -> ()

let invoke ?environment arguments =
  let previous = Sys.getcwd () in
  Unix.chdir "..";
  Fun.protect
    ~finally:(fun () -> Unix.chdir previous)
    (fun () -> Exec.run ?environment (executable :: arguments))

let planning_does_not_execute_commands () =
  let result = invoke [ "--plan"; "check" ] in
  require (result.status = Exec.Exited 0) "planning failed";
  require
    (Exec.contains result.stdout "\"dune\" \"build\" \"@fmt\"")
    "format verification disappeared";
  require
    (Exec.contains result.stdout ".x/verify/verify.exe")
    "native verifier disappeared"

let forwarded_arguments_remain_literal () =
  let marker = "not shell: $(exit 97)" in
  let result = invoke [ "--plan"; "bench"; marker ] in
  require (result.status = Exec.Exited 0) "planning failed";
  require
    (Exec.contains result.stdout (Printf.sprintf "%S" marker))
    "argument spelling was lost"

let mutation_plans_build_and_forward () =
  let result = invoke [ "--plan"; "mutate"; "lib/size_change" ] in
  require (result.status = Exec.Exited 0) "planning failed";
  require
    (Exec.contains result.stdout ".x/mutate/mutate.exe")
    "the mutator is not built";
  require
    (Exec.contains result.stdout "\"lib/size_change\"")
    "the directory was not forwarded"

let invalid_tasks_are_rejected () =
  List.iter
    (fun arguments ->
      require
        ((invoke arguments).status = Exec.Exited 2)
        "invalid task was accepted")
    [
      [ "missing" ];
      [ "check"; "unexpected" ];
      [ "benchmark"; "a"; "b" ];
      [ "mutate" ];
    ]

let system_mode_does_not_require_nix () =
  Exec.with_directory (fun directory ->
      let self =
        if Filename.is_relative Sys.executable_name then
          Filename.concat (Sys.getcwd ()) Sys.executable_name
        else Sys.executable_name
      in
      List.iter
        (fun name -> Unix.symlink self (Filename.concat directory name))
        [ "opam"; "agda" ];
      let environment = [| "PATH=" ^ directory; "AGX_X_MOCK=1" |] in
      List.iter
        (fun arguments ->
          let result = invoke ~environment arguments in
          require (result.status = Exec.Exited 0) (result.stdout ^ result.stderr);
          require
            (Exec.contains result.stdout "--columns=name,version")
            "system toolchain invocation disappeared";
          require
            (Exec.contains result.stdout
               ("cargo-cache="
               ^ Filename.concat
                   (Filename.dirname (Sys.getcwd ()))
                   ".tools/cranelift"))
            "the child did not receive the persistent Cargo cache")
        [ [ "toolchain" ]; [ "--system"; "toolchain" ] ];
      List.iter
        (fun arguments ->
          require
            ((invoke arguments).status = Exec.Exited 0)
            "global option order changed task behavior")
        [ [ "--system"; "--plan"; "build" ]; [ "--plan"; "--system"; "build" ] ])

let () =
  mock_child ();
  run "x"
    [
      case "planning does not execute" planning_does_not_execute_commands;
      case "forwarded arguments are literal" forwarded_arguments_remain_literal;
      case "mutation plans build and forward" mutation_plans_build_and_forward;
      case "invalid tasks fail" invalid_tasks_are_rejected;
      case "system mode runs without Nix" system_mode_does_not_require_nix;
    ]
