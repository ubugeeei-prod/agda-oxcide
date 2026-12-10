let describe, require = Test.(describe, require)
let mutate = ref ""

let expect code arguments =
  let result = Exec.run (!mutate :: arguments) in
  require
    (result.status = Exec.Exited code)
    (Printf.sprintf "expected exit %d for [%s]: %s%s" code
       (String.concat " " arguments)
       result.stdout result.stderr);
  result

let () =
  mutate :=
    if Filename.is_relative Sys.argv.(1) then
      Filename.concat (Sys.getcwd ()) Sys.argv.(1)
    else Sys.argv.(1);
  describe "mutate command" @@ fun it ->
  it "should ensure that help is printed" (fun () ->
      let result = expect 0 [ "--help" ] in
      require
        (Exec.contains result.stdout "DIRECTORY")
        "the usage names the directory");
  it "should ensure that invalid invocations are usage errors" (fun () ->
      ignore (expect 2 []);
      ignore (expect 2 [ "--timeout"; "0"; "." ]);
      ignore (expect 2 [ "--timeout"; "soon"; "." ]);
      ignore (expect 2 [ "/nonexistent/agx_mutate_target" ]);
      ignore (expect 2 [ "."; "/nonexistent/agx_mutate_tests" ]))
