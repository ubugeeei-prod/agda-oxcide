type status = Exited of int | Signaled of int | Timed_out
type result = { status : status; stdout : string; stderr : string }
type stream = Stdout | Stderr

let rec remove path =
  match (Unix.lstat path).Unix.st_kind with
  | Unix.S_DIR ->
      Sys.readdir path
      |> Array.iter (fun name -> remove (Filename.concat path name));
      Unix.rmdir path
  | _ -> Unix.unlink path

let with_directory action =
  let directory = Filename.temp_file "agx_" "" in
  Sys.remove directory;
  Unix.mkdir directory 0o700;
  Fun.protect ~finally:(fun () -> remove directory) (fun () -> action directory)

let contains text fragment =
  let length = String.length fragment in
  let rec search position =
    position + length <= String.length text
    && (String.sub text position length = fragment || search (position + 1))
  in
  search 0

let run ?(environment = Unix.environment ()) ?(input = "") ?(timeout = 30.)
    ?(max_output = 16 * 1024 * 1024) ?on_output arguments =
  if timeout <= 0. || (not (Float.is_finite timeout)) || max_output < 0 then
    invalid_arg "Exec.run: invalid capture limit";
  match arguments with
  | [] -> invalid_arg "Exec.run: missing executable"
  | program :: _ ->
      with_directory (fun directory ->
          let path name = Filename.concat directory name in
          Out_channel.with_open_bin (path "input") (fun channel ->
              output_string channel input);
          let descriptors = ref [] in
          let open_file name flags =
            let descriptor = Unix.openfile (path name) flags 0o600 in
            descriptors := descriptor :: !descriptors;
            descriptor
          in
          let child =
            Fun.protect
              ~finally:(fun () -> List.iter Unix.close !descriptors)
              (fun () ->
                let input = open_file "input" [ Unix.O_RDONLY ] in
                let output =
                  open_file "output" [ Unix.O_WRONLY; Unix.O_CREAT ]
                in
                let error = open_file "error" [ Unix.O_WRONLY; Unix.O_CREAT ] in
                Unix.create_process_env program (Array.of_list arguments)
                  environment input output error)
          in
          let reaped = ref false in
          let stop () =
            if not !reaped then (
              (try Unix.kill child Sys.sigkill
               with Unix.Unix_error (Unix.ESRCH, _, _) -> ());
              ignore (Unix.waitpid [] child);
              reaped := true)
          in
          let readers = ref [] in
          let close () =
            stop ();
            List.iter (fun (_, descriptor, _) -> Unix.close descriptor) !readers
          in
          Fun.protect ~finally:close (fun () ->
              (match on_output with
              | None -> ()
              | Some _ ->
                  List.iter
                    (fun (stream, name) ->
                      let descriptor =
                        Unix.openfile (path name) [ Unix.O_RDONLY ] 0
                      in
                      readers := (stream, descriptor, ref 0) :: !readers)
                    [ (Stdout, "output"); (Stderr, "error") ]);
              let buffer = Bytes.create 8192 in
              let drain () =
                match on_output with
                | None -> ()
                | Some emit ->
                    List.iter
                      (fun (stream, descriptor, received) ->
                        let rec read () =
                          let length =
                            Unix.read descriptor buffer 0 (Bytes.length buffer)
                          in
                          if length > 0 then (
                            if length > max_output - !received then
                              failwith "Exec.run: capture limit exceeded";
                            received := !received + length;
                            emit stream (Bytes.sub_string buffer 0 length);
                            read ())
                        in
                        read ())
                      !readers
              in
              let deadline = Unix.gettimeofday () +. timeout in
              let rec wait () =
                drain ();
                List.iter
                  (fun name ->
                    if (Unix.stat (path name)).Unix.st_size > max_output then
                      failwith "Exec.run: capture limit exceeded")
                  [ "output"; "error" ];
                match Unix.waitpid [ Unix.WNOHANG ] child with
                | 0, _ ->
                    if Unix.gettimeofday () >= deadline then (
                      stop ();
                      Timed_out)
                    else (
                      ignore (Unix.select [] [] [] 0.01);
                      wait ())
                | _, status -> (
                    reaped := true;
                    match status with
                    | Unix.WEXITED code -> Exited code
                    | Unix.WSIGNALED signal | Unix.WSTOPPED signal ->
                        Signaled signal)
              in
              let status = wait () in
              drain ();
              let read name =
                let file = path name in
                if (Unix.stat file).Unix.st_size > max_output then
                  failwith "Exec.run: capture limit exceeded";
                In_channel.with_open_bin file In_channel.input_all
              in
              { status; stdout = read "output"; stderr = read "error" }))
