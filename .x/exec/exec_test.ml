open Test_support

let self =
  if Filename.is_relative Sys.executable_name then
    Filename.concat (Sys.getcwd ()) Sys.executable_name
  else Sys.executable_name

let child () =
  match Array.to_list Sys.argv with
  | _ :: "--echo" :: arguments ->
      print_string (In_channel.input_all stdin);
      List.iter (fun argument -> print_string ("[" ^ argument ^ "]")) arguments;
      prerr_string "separate error";
      exit 0
  | [ _; "--exit" ] -> exit 17
  | [ _; "--wait" ] ->
      ignore (Unix.select [] [] [] 5.);
      exit 0
  | [ _; "--large" ] ->
      print_string (String.make 65536 'x');
      prerr_string (String.make 65536 'y');
      exit 0
  | [ _; "--progress"; marker ] ->
      print_endline "ready";
      while not (Sys.file_exists marker) do
        ignore (Unix.select [] [] [] 0.005)
      done;
      print_endline "finished";
      exit 0
  | _ -> ()

let argument_vectors_are_literal () =
  let arguments = [ "two words"; "$(exit 1)"; "'quoted'"; "line\nbreak" ] in
  let result = Exec.run ~input:"input\000" (self :: "--echo" :: arguments) in
  require (result.status = Exec.Exited 0) "child did not succeed";
  equal_string
    ~expected:
      ("input\000"
      ^ String.concat "" (List.map (fun s -> "[" ^ s ^ "]") arguments))
    result.stdout;
  equal_string ~expected:"separate error" result.stderr

let failures_and_timeouts_remain_distinct () =
  require
    ((Exec.run [ self; "--exit" ]).status = Exec.Exited 17)
    "exit status was lost";
  require
    ((Exec.run ~timeout:0.02 [ self; "--wait" ]).status = Exec.Timed_out)
    "timeout was lost"

let output_does_not_deadlock_on_pipe_capacity () =
  let result = Exec.run [ self; "--large" ] in
  equal_int ~expected:65536 (String.length result.stdout);
  equal_int ~expected:65536 (String.length result.stderr);
  raises ~expected:"bounded capture"
    ~matches:(function Failure _ -> true | _ -> false)
    (fun () -> ignore (Exec.run ~max_output:16 [ self; "--large" ]))

let private_directories_are_removed_without_following_links () =
  Exec.with_directory (fun outside ->
      let retained = Filename.concat outside "retained" in
      Out_channel.with_open_bin retained (fun channel ->
          output_string channel "owned");
      let removed = ref "" in
      raises ~expected:"original failure"
        ~matches:(function Not_found -> true | _ -> false)
        (fun () ->
          Exec.with_directory (fun temporary ->
              removed := temporary;
              Unix.symlink outside (Filename.concat temporary "link");
              raise Not_found));
      require (not (Sys.file_exists !removed)) "temporary directory survived";
      require (Sys.file_exists retained) "cleanup followed a symbolic link")

let progress_is_observed_before_the_child_can_finish () =
  Exec.with_directory (fun directory ->
      let marker = Filename.concat directory "continue" in
      let chunks = Buffer.create 32 in
      let result =
        Exec.run ~timeout:2.
          ~on_output:(fun stream bytes ->
            if stream = Exec.Stdout then (
              Buffer.add_string chunks bytes;
              if Exec.contains (Buffer.contents chunks) "ready" then
                Out_channel.with_open_bin marker (fun _ -> ())))
          [ self; "--progress"; marker ]
      in
      expect result.status |> to_equal (Exec.Exited 0);
      expect result.stdout |> to_equal ~show:Fun.id "ready\nfinished\n";
      expect (Buffer.contents chunks) |> to_equal ~show:Fun.id result.stdout)

let streaming_keeps_channels_and_statuses_distinct () =
  let stdout = Buffer.create 32 and stderr = Buffer.create 32 in
  let result =
    Exec.run
      ~on_output:(fun stream bytes ->
        Buffer.add_string
          (if stream = Exec.Stdout then stdout else stderr)
          bytes)
      [ self; "--echo" ]
  in
  expect (Buffer.contents stdout) |> to_equal ~show:Fun.id result.stdout;
  expect (Buffer.contents stderr) |> to_equal ~show:Fun.id result.stderr;
  let result = Exec.run ~on_output:(fun _ _ -> ()) [ self; "--exit" ] in
  expect result.status |> to_equal (Exec.Exited 17)

let () =
  child ();
  describe "exec"
    [
      it "should ensure that argument vectors are literal"
        argument_vectors_are_literal;
      it "should ensure that statuses remain distinct"
        failures_and_timeouts_remain_distinct;
      it "should ensure that large output is bounded"
        output_does_not_deadlock_on_pipe_capacity;
      it "should ensure that private cleanup preserves linked files"
        private_directories_are_removed_without_following_links;
      it "should deliver progress before the child finishes"
        progress_is_observed_before_the_child_can_finish;
      it "should preserve separate streams and exit statuses while streaming"
        streaming_keeps_channels_and_statuses_distinct;
    ]
