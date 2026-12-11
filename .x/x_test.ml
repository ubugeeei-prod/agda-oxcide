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
      Printf.printf "snapshot=%s\n"
        (Option.value ~default:"missing" (Sys.getenv_opt "AGX_SNAP_DIR"));
      Printf.printf "shell=%s\n"
        (Option.value ~default:"missing" (Sys.getenv_opt "AGX_X_SHELL"));
      exit 0
  | Some "1", "nix" -> (
      (* A development shell that counts its entries and prepends to PATH. *)
      match Array.to_list Sys.argv with
      | [ _; "develop"; "--profile"; profile; "--command"; "env"; "-0" ] ->
          Out_channel.with_open_bin profile ignore;
          Out_channel.with_open_gen [ Open_append; Open_creat; Open_binary ]
            0o600 "nix_entries.log" (fun channel ->
              output_string channel "develop\n");
          List.iter
            (fun entry -> print_string (entry ^ "\000"))
            [
              "AGX_DEV_SHELL=1";
              "AGX_X_SHELL=entered";
              "TMPDIR=/removed/with/the/shell";
              "PATH=/nix/store/missing/bin:"
              ^ Option.value ~default:"" (Sys.getenv_opt "PATH");
            ];
          exit 0
      | _ ->
          prerr_endline "unexpected nix invocation";
          exit 97)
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
  it "should forward forced verification and bypass the shared build cache"
    (fun () ->
      let result = invoke [ "--plan"; "check"; "--full"; "--no-cache" ] in
      require (result.status = Exec.Exited 0) result.stderr;
      require
        (Exec.contains result.stdout
           "\"dune\" \"build\" \"--cache=disabled\" \".x/verify/verify.exe\"")
        "the verifier build can still use the shared cache";
      require
        (Exec.contains result.stdout
           "\"_build/default/.x/verify/verify.exe\" \"all\" \"--full\" \
            \"--no-cache\"")
        "the verification options were not forwarded");
  it "should ensure that forwarded arguments are literal" (fun () ->
      let marker = "not shell: $(exit 97)" in
      let result = invoke [ "--plan"; "bench"; marker ] in
      require (result.status = Exec.Exited 0) "planning failed";
      require
        (Exec.contains result.stdout (Printf.sprintf "%S" marker))
        "argument spelling was lost");
  it "should build the release server for the LSP I/O benchmark" (fun () ->
      let result =
        invoke [ "--plan"; "bench-lsp"; "stdio_4k"; "--runs"; "3" ]
      in
      require (result.status = Exec.Exited 0) result.stderr;
      require
        (Exec.contains result.stdout
           {|"--profile" "release" "agda-oxcide/bin/agx.exe" ".x/bench/bench.exe"|})
        "the release server and benchmark are not built together";
      require
        (Exec.contains result.stdout
           {|"bench-lsp" "_build/default/agda-oxcide/bin/agx.exe" "stdio_4k" "--runs" "3"|})
        "the benchmark did not receive the server and arguments");
  it "should ensure that mutation plans build and forward" (fun () ->
      let result = invoke [ "--plan"; "mutate"; "lib/size_change" ] in
      require (result.status = Exec.Exited 0) "planning failed";
      require
        (Exec.contains result.stdout ".x/mutate/mutate_run.exe")
        "the mutator is not built";
      require
        (Exec.contains result.stdout "\"lib/size_change\"")
        "the directory was not forwarded");
  it "should ensure that coverage plans build and forward" (fun () ->
      let result = invoke [ "--plan"; "cover"; "--missed"; "lib/json" ] in
      require (result.status = Exec.Exited 0) "planning failed";
      require
        (Exec.contains result.stdout ".x/cover/cover_run.exe")
        "the coverage runner is not built";
      require
        (Exec.contains result.stdout "\"--missed\" \"lib/json\"")
        "the arguments were not forwarded";
      require
        ((invoke [ "--plan"; "cover" ]).status = Exec.Exited 0)
        "the default directories were refused");
  it "should collect snapshots through native tests and forward review paths"
    (fun () ->
      let all = invoke [ "--plan"; "snap"; "test" ] in
      require (all.status = Exec.Exited 0) "snapshot test planning failed";
      require
        (Exec.contains all.stdout
           "\"_build/default/.x/verify/verify.exe\" \"native\" \"--full\"")
        "snapshot collection bypassed the native test workflow";
      let targeted = invoke [ "--plan"; "snap"; "test"; "@lib/diag/runtest" ] in
      require (targeted.status = Exec.Exited 0) "targeted snapshot plan failed";
      require
        (Exec.contains targeted.stdout
           "\"build\" \"--force\" \"@lib/diag/runtest\"")
        "the test alias did not rerun";
      let marker = "lib/diag/literal $(exit 97).snap" in
      let review = invoke [ "--plan"; "snap"; "review"; marker ] in
      require (review.status = Exec.Exited 0) "snapshot review plan failed";
      require
        (Exec.contains review.stdout
           (Printf.sprintf
              "\"_build/default/.x/snap/snap_run.exe\" \"review\" %S" marker))
        "the review path changed before reaching the driver";
      require
        ((invoke [ "--plan"; "snap"; "test"; "--root" ]).status = Exec.Exited 2)
        "a non-alias argument was accepted");
  it "should enable proposals only during snapshot collection" (fun () ->
      Exec.with_directory (fun directory ->
          let self =
            if Filename.is_relative Sys.executable_name then
              Filename.concat (Sys.getcwd ()) Sys.executable_name
            else Sys.executable_name
          in
          Unix.symlink self (Filename.concat directory "opam");
          let environment =
            [| "PATH=" ^ directory; "AGX_X_MOCK=1"; "AGX_SNAP_DIR=stale" |]
          in
          let normal = invoke ~environment [ "--system"; "test" ] in
          require (normal.status = Exec.Exited 0) normal.stderr;
          require
            (Exec.contains normal.stdout "snapshot=missing")
            "a regular test inherited proposal mode";
          let capture = invoke ~environment [ "--system"; "snap"; "test" ] in
          require (capture.status = Exec.Exited 0) capture.stderr;
          require
            (Exec.contains capture.stdout
               ("snapshot="
               ^ Filename.concat
                   (Filename.dirname (Sys.getcwd ()))
                   ".tools/snap"))
            "snapshot tests did not receive the workspace proposal directory"));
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
  it "should enter the development shell once and keep global options"
    (fun () ->
      Exec.with_directory (fun root ->
          let tools = Filename.concat root "path" in
          Unix.mkdir tools 0o700;
          List.iter
            (fun name ->
              Unix.symlink
                (if Filename.is_relative Sys.executable_name then
                   Filename.concat (Sys.getcwd ()) Sys.executable_name
                 else Sys.executable_name)
                (Filename.concat tools name))
            [ "nix"; "opam"; "agda" ];
          List.iter
            (fun name ->
              Out_channel.with_open_bin (Filename.concat root name) (fun _ ->
                  ()))
            [ "dune-workspace"; "flake.nix"; "flake.lock" ];
          let environment =
            [| "PATH=" ^ tools; "AGX_X_MOCK=1"; "TMPDIR=/outer" |]
          in
          let previous = Sys.getcwd () in
          Unix.chdir root;
          Fun.protect
            ~finally:(fun () -> Unix.chdir previous)
            (fun () ->
              List.iter
                (fun _ ->
                  let result =
                    Exec.run ~environment
                      [ executable; "--output"; "compact"; "toolchain" ]
                  in
                  require
                    (result.status = Exec.Exited 0)
                    (result.stdout ^ result.stderr);
                  require
                    (Exec.contains result.stdout "shell=entered")
                    "the task did not run in the development shell";
                  require
                    (Exec.contains result.stdout "output=compact")
                    "entering the shell dropped a global option")
                [ (); () ];
              require
                (In_channel.with_open_bin "nix_entries.log" In_channel.input_all
                = "develop\n")
                "the development shell was evaluated again")));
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
