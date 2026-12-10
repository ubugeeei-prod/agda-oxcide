let describe, require = Test.(describe, require)
let cover = ref ""

let run_with_exit code arguments =
  let result = Exec.run ~timeout:300. (!cover :: arguments) in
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

let library =
  ( "dune",
    "(library (name subject) (modules subject))\n\
     (test (name subject_test) (modules subject_test) (libraries subject))\n" )

let subject =
  ( "subject.ml",
    "let classify n =\n\
    \  if n > 0 then \"positive\"\n\
    \  else \"other\"\n\n\
     let unused x = x + 1\n\
     let checked a b = a && b\n" )

let () =
  cover :=
    if Filename.is_relative Sys.argv.(1) then
      Filename.concat (Sys.getcwd ()) Sys.argv.(1)
    else Sys.argv.(1);
  describe "cover command" @@ fun it ->
  it "should print help" (fun () ->
      let result = run_with_exit 0 [ "--help" ] in
      require
        (Exec.contains result.stdout "DIRECTORY")
        "the usage names the directory");
  it "should treat invalid invocations as usage errors" (fun () ->
      ignore (run_with_exit 2 [ "--unknown" ]);
      ignore (run_with_exit 2 [ "/nonexistent/agx_cover_target" ]);
      ignore
        (run_with_exit 2 [ "--tests"; "/nonexistent/agx_cover_tests"; "." ]));
  it "should count the lines and outcomes that the tests reach" (fun () ->
      with_project
        [
          library;
          subject;
          ( "subject_test.ml",
            {|let () =
  if Subject.classify 1 <> "positive" then failwith "wrong class";
  if Subject.checked true false then failwith "wrong conjunction"
|}
          );
        ]
        (fun () ->
          let result = run_with_exit 0 [ "." ] in
          require
            (Exec.contains result.stdout "subject.ml"
            && Exec.contains result.stdout "lines     2/4"
            && Exec.contains result.stdout "outcomes     2/4")
            result.stdout;
          require
            (not (Exec.contains result.stdout "subject_test.ml"))
            "a test was measured";
          let listed = run_with_exit 0 [ "--missed"; "--tests"; "."; "." ] in
          List.iter
            (fun line ->
              require (Exec.contains listed.stdout line) listed.stdout)
            [
              "  lines 3, 5\n";
              "  3:7 else\n";
              "  6:18 && left false\n";
              "total";
            ];
          let read path = In_channel.with_open_bin path In_channel.input_all in
          require
            (Exec.contains (read ".tools/coverage/report.txt") "  3:7 else\n")
            "the report file lacks the missed outcomes";
          require
            (Exec.contains
               (read ".tools/coverage/coverage.json")
               "\"lines\":4,\"lines_hit\":2,\"outcomes\":4,\"outcomes_hit\":2")
            (read ".tools/coverage/coverage.json");
          require
            (read "subject.ml" = snd subject)
            "the working tree was changed"));
  it "should report nothing reached for a module that no test links" (fun () ->
      with_project
        [
          ( "dune",
            "(library (name subject) (modules subject))\n\
             (test (name subject_test) (modules subject_test))\n" );
          subject;
          ("subject_test.ml", "let () = ()\n");
        ]
        (fun () ->
          let result = run_with_exit 0 [ "." ] in
          require
            (Exec.contains result.stdout "lines     0/4"
            && Exec.contains result.stdout "outcomes     0/4")
            result.stdout));
  it "should fail when a test fails with every region counted" (fun () ->
      with_project
        [
          library;
          subject;
          ("subject_test.ml", "let () = failwith \"broken test\"\n");
        ]
        (fun () ->
          let result = run_with_exit 1 [ "." ] in
          require
            (Exec.contains result.stderr "the tests do not pass")
            result.stderr));
  it "should fail when no implementation is below the directories" (fun () ->
      with_project
        [
          ("dune", "(test (name only_test))\n");
          ("only_test.ml", "let () = ()\n");
        ]
        (fun () ->
          let result = run_with_exit 1 [ "." ] in
          require
            (Exec.contains result.stderr "no implementations below .")
            result.stderr))
