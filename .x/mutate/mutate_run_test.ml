let describe, require, contains = Test.(describe, require, contains)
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
      Exec.in_directory root (fun () ->
          let git = Exec.run [ "git"; "init"; "--quiet" ] in
          require (git.status = Exec.Exited 0) git.stderr;
          List.iter
            (fun (path, contents) ->
              let parent = Filename.dirname path in
              if not (Sys.file_exists parent) then Unix.mkdir parent 0o755;
              Out_channel.with_open_bin path (fun channel ->
                  output_string channel contents))
            (("dune-project", "(lang dune 3.0)\n")
            :: ("dune-workspace", "(lang dune 3.0)\n")
            :: files);
          action ()))

let () =
  mutate := Exec.absolute Sys.argv.(1);
  describe "mutate command" @@ fun it ->
  it "should ensure that help is printed" (fun () ->
      let result = run_with_exit 0 [ "--help" ] in
      require
        (contains result.stdout "DIRECTORY")
        "the usage names the directory");
  it "should ensure that invalid invocations are usage errors" (fun () ->
      ignore (run_with_exit 2 []);
      ignore (run_with_exit 2 [ "--timeout"; "0"; "." ]);
      ignore (run_with_exit 2 [ "--timeout"; "soon"; "." ]);
      ignore (run_with_exit 2 [ "/nonexistent/agx_mutate_target" ]);
      ignore (run_with_exit 2 [ "."; "/nonexistent/agx_mutate_tests" ]);
      with_project
        [ ("subject.ml", "let x = 1\n"); ("other.ml", "let y = 2\n") ]
        (fun () ->
          (* A test argument of a file target must be a test file. *)
          ignore (run_with_exit 2 [ "subject.ml"; "other.ml" ]);
          ignore (run_with_exit 2 [ "subject.ml"; "missing_test.ml" ])));
  it "should mutate one implementation file against the tests it names"
    (fun () ->
      with_project
        [
          ( "dune",
            "(library (name subject) (modules subject other))\n\
             (test (name subject_test) (modules subject_test)\n\
             (libraries subject))\n\
             (test (name other_test) (modules other_test)\n\
             (libraries subject))\n" );
          ("subject.ml", "let output = string_of_bool true\n");
          ("other.ml", "let output = string_of_bool false\n");
          ( "subject_test.ml",
            {|let () = if Subject.output <> "true" then failwith "changed"
|} );
          ("other_test.ml", "let () = ()\n");
        ]
        (fun () ->
          (* Only [subject.ml] is mutated; [other_test] would not notice. *)
          let result = run_with_exit 0 [ "subject.ml"; "other_test.ml" ] in
          require
            (contains result.stdout
               "1 mutants: 0 killed, 0 timed out, 1 survived")
            result.stdout;
          let result = run_with_exit 0 [ "subject.ml" ] in
          require
            (contains result.stdout
               "1 mutants: 1 killed, 0 timed out, 0 survived")
            result.stdout));
  it "should compare mutants against a snapshot in .snap on a clean build"
    (fun () ->
      with_project
        [
          ( "dune",
            "(dirs :standard .snap)\n\
             (data_only_dirs .snap)\n\
             (library (name subject) (modules subject))\n\
             (test (name subject_test) (modules subject_test)\n\
             (libraries subject) (deps .snap/expected.snap))\n" );
          ("subject.ml", "let output = string_of_bool true\n");
          ( "subject_test.ml",
            {|let () =
  let expected = In_channel.with_open_text ".snap/expected.snap" input_line in
  if Subject.output <> expected then failwith "snapshot mismatch"
|}
          );
          (".snap/expected.snap", "true\n");
        ]
        (fun () ->
          let result = run_with_exit 0 [ "." ] in
          require
            (contains result.stdout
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
            (contains result.stdout
               "1 mutants: 1 killed, 0 timed out, 0 survived")
            result.stdout))
