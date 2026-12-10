open Test_support

let mutate = ref ""

let expect code arguments =
  let result = Exec.run (!mutate :: arguments) in
  require
    (result.status = Exec.Exited code)
    (Printf.sprintf "expected exit %d for [%s]: %s%s" code
       (String.concat " " arguments)
       result.stdout result.stderr);
  result

let help_is_printed () =
  let result = expect 0 [ "--help" ] in
  require
    (Exec.contains result.stdout "DIRECTORY")
    "the usage names the directory"

let invalid_invocations_are_usage_errors () =
  ignore (expect 2 []);
  ignore (expect 2 [ "--timeout"; "0"; "." ]);
  ignore (expect 2 [ "--timeout"; "soon"; "." ]);
  ignore (expect 2 [ "/nonexistent/agx_mutate_target" ]);
  ignore (expect 2 [ "."; "/nonexistent/agx_mutate_tests" ])

let () =
  mutate :=
    if Filename.is_relative Sys.argv.(1) then
      Filename.concat (Sys.getcwd ()) Sys.argv.(1)
    else Sys.argv.(1);
  describe "mutate"
    [
      it "should ensure that help is printed" help_is_printed;
      it "should ensure that invalid invocations are usage errors"
        invalid_invocations_are_usage_errors;
    ]
