let describe, require = Test.(describe, require)
let mutate = ref ""

let run_with_exit code arguments =
  let result = Exec.run (!mutate :: arguments) in
  require
    (result.status = Exec.Exited code)
    (Printf.sprintf "expected exit %d for [%s]: %s%s" code
       (String.concat " " arguments)
       result.stdout result.stderr);
  result

let with_project files action =
  Exec.with_directory (fun root ->
      let cwd = Sys.getcwd () in
      Unix.chdir root;
      Fun.protect
        ~finally:(fun () -> Unix.chdir cwd)
        (fun () ->
          let git = Exec.run [ "git"; "init"; "--quiet" ] in
          require (git.status = Exec.Exited 0) git.stderr;
          List.iter
            (fun (path, contents) ->
              Out_channel.with_open_bin path (fun channel ->
                  output_string channel contents))
            (("dune-project", "(lang dune 3.0)\n")
            :: ("dune-workspace", "(lang dune 3.0)\n")
            :: files);
          action ()))

let () =
  mutate :=
    if Filename.is_relative Sys.argv.(1) then
      Filename.concat (Sys.getcwd ()) Sys.argv.(1)
    else Sys.argv.(1);
  describe "mutate command" @@ fun it ->
  it "should ensure that help is printed" (fun () ->
      let result = run_with_exit 0 [ "--help" ] in
      require
        (Exec.contains result.stdout "DIRECTORY")
        "the usage names the directory");
  it "should ensure that invalid invocations are usage errors" (fun () ->
      ignore (run_with_exit 2 []);
      ignore (run_with_exit 2 [ "--timeout"; "0"; "." ]);
      ignore (run_with_exit 2 [ "--timeout"; "soon"; "." ]);
      ignore (run_with_exit 2 [ "/nonexistent/agx_mutate_target" ]);
      ignore (run_with_exit 2 [ "."; "/nonexistent/agx_mutate_tests" ]));
  it "should compare mutants against a colocated snapshot on a clean build"
    (fun () ->
      with_project
        [
          ( "dune",
            "(library (name subject) (modules subject))\n\
             (test (name subject_test) (modules subject_test)\n\
             (libraries subject) (deps expected.snap))\n" );
          ("subject.ml", "let output = string_of_bool true\n");
          ( "subject_test.ml",
            {|let () =
  let expected = In_channel.with_open_text "expected.snap" input_line in
  if Subject.output <> expected then failwith "snapshot mismatch"
|}
          );
          ("expected.snap", "true\n");
        ]
        (fun () ->
          let result = run_with_exit 0 [ "." ] in
          require
            (Exec.contains result.stdout
               "1 mutants: 1 killed, 0 timed out, 0 survived")
            result.stdout));
  it "should negate a condition without narrowing its inferred shared mode"
    (fun () ->
      with_project
        [
          ( "dune",
            "(library (name subject) (modules subject))\n\
             (test (name subject_test) (modules subject_test)\n\
             (libraries subject))\n" );
          ( "subject.ml",
            "let render value = if value then \"on\" else \"off\"\n\
             let as_shared (fn : bool @ shared -> string) = fn\n\
             let run = as_shared render\n" );
          ( "subject_test.ml",
            {|let () = if Subject.run true <> "on" then failwith "changed condition"
|}
          );
        ]
        (fun () ->
          let result = run_with_exit 0 [ "." ] in
          require
            (Exec.contains result.stdout
               "1 mutants: 1 killed, 0 timed out, 0 survived")
            result.stdout))
