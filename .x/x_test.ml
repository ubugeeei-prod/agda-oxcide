let describe, require = Test.(describe, require)
let executable = Filename.concat (Sys.getcwd ()) "x.exe"

let mock_child () =
  match (Sys.getenv_opt "AGX_X_MOCK", Filename.basename Sys.argv.(0)) with
  | Some "1", ("opam" | "agda") ->
      Array.iter print_endline Sys.argv;
      Printf.printf "cargo-cache=%s\n"
        (Option.value ~default:"missing"
           (Sys.getenv_opt "AGX_CARGO_TARGET_DIR"));
      Printf.printf "output=%s\n"
        (Option.value ~default:"missing" (Sys.getenv_opt "AGX_DEV_OUTPUT"));
      Printf.printf "color=%s\n"
        (Option.value ~default:"missing" (Sys.getenv_opt "AGX_DEV_COLOR"));
      exit 0
  | _ -> ()

let invoke ?environment arguments =
  let previous = Sys.getcwd () in
  Unix.chdir "..";
  Fun.protect
    ~finally:(fun () -> Unix.chdir previous)
    (fun () -> Exec.run ?environment (executable :: arguments))

let () =
  mock_child ();
  describe "x" @@ fun it ->
  it "should ensure that planning does not execute" (fun () ->
      let result = invoke [ "--plan"; "check" ] in
      require (result.status = Exec.Exited 0) "planning failed";
      require
        (Exec.contains result.stdout
           "\"_build/default/.x/verify/verify.exe\" \"all\"")
        "the full verification action disappeared";
      require
        (Exec.contains result.stdout ".x/verify/verify.exe")
        "native verifier disappeared");
  it "should ensure that forwarded arguments are literal" (fun () ->
      let marker = "not shell: $(exit 97)" in
      let result = invoke [ "--plan"; "bench"; marker ] in
      require (result.status = Exec.Exited 0) "planning failed";
      require
        (Exec.contains result.stdout (Printf.sprintf "%S" marker))
        "argument spelling was lost");
  it "should ensure that mutation plans build and forward" (fun () ->
      let result = invoke [ "--plan"; "mutate"; "lib/size_change" ] in
      require (result.status = Exec.Exited 0) "planning failed";
      require
        (Exec.contains result.stdout ".x/mutate/mutate_run.exe")
        "the mutator is not built";
      require
        (Exec.contains result.stdout "\"lib/size_change\"")
        "the directory was not forwarded");
  it "should build the exact executable passed to the corpus runner" (fun () ->
      let result =
        invoke [ "--plan"; "corpus"; "--fixture"; "agda"; "--jobs"; "3" ]
      in
      require (result.status = Exec.Exited 0) "planning failed";
      require
        (Exec.contains result.stdout
           "\"--profile\" \"dev\" \"agda-oxcide/bin/agx.exe\" \
            \".x/bench/bench.exe\"")
        "the corpus plan did not build agx and the runner together";
      require
        (Exec.contains result.stdout
           "\"corpus\" \"_build/default/agda-oxcide/bin/agx.exe\" \
            \"--fixture\" \"agda\" \"--jobs\" \"3\"")
        "the corpus runner lost its executable or flags");
  it "should ensure that invalid tasks fail" (fun () ->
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
          [ "--color"; "rainbow"; "test" ];
          [ "--output"; "verbose"; "test" ];
        ]);
  it "should ensure that system mode runs without Nix" (fun () ->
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
              require
                (result.status = Exec.Exited 0)
                (result.stdout ^ result.stderr);
              require
                (Exec.contains result.stdout "--columns=name,version")
                "system toolchain invocation disappeared";
              require
                (Exec.contains result.stdout "output=compact")
                "the child did not receive the selected output mode";
              require
                (Exec.contains result.stdout "color=never")
                "the child did not receive the selected color mode";
              require
                (Exec.contains result.stdout
                   ("cargo-cache="
                   ^ Filename.concat
                       (Filename.dirname (Sys.getcwd ()))
                       ".tools/cranelift"))
                "the child did not receive the persistent Cargo cache")
            [
              [ "--output"; "compact"; "--color"; "never"; "toolchain" ];
              [
                "--system";
                "--output";
                "compact";
                "--color";
                "never";
                "toolchain";
              ];
            ];
          List.iter
            (fun arguments ->
              require
                ((invoke arguments).status = Exec.Exited 0)
                "global option order changed task behavior")
            [
              [ "--system"; "--plan"; "build" ];
              [ "--plan"; "--system"; "build" ];
            ]))
