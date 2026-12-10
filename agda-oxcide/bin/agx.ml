open Agx_cli
open Cli_io

let read_channel channel limit =
  let build = Build.create ~initial_capacity:(min 4096 limit) ~limit in
  let buffer = Bytes.create (max 1 (min 65536 limit)) in
  let rec read () =
    let remaining = limit - Build.length build in
    let length =
      input channel buffer 0 (min (Bytes.length buffer) (remaining + 1))
    in
    if length = 0 then Ok (Source.of_string (Build.contents build))
    else if length > remaining then Error Input_limit
    else (
      Build.append_bytes_slice build buffer ~start:0 ~length;
      read ())
  in
  read ()

let read_file path limit =
  In_channel.with_open_bin path (fun channel -> read_channel channel limit)

let read : type a. a Cli_io.input -> limit:int -> (a, read_error) result =
 fun input ~limit ->
  try
    match input with
    | Stdin -> read_channel stdin limit
    | File path -> read_file path limit
    | Import path ->
        if Sys.file_exists path then
          Result.map Option.some (read_file path limit)
        else Ok None
  with Sys_error message -> Error (Io_error message)

let channel = function Stdout -> stdout | Stderr -> stderr

let serve_lsp () =
  let workspace = Workspace.create ~hash_seed:(Random.bits ()) () in
  let session = Lsp.create ~workspace () in
  let next_byte () = input_char stdin in
  let rec loop () =
    match Json_rpc.read_length next_byte with
    | None -> 1
    | Some length -> (
        let body =
          try really_input_string stdin length
          with End_of_file ->
            raise (Json_rpc.Framing_error "truncated message body")
        in
        let result = Lsp.receive session body in
        List.iter
          (fun message ->
            let body = Lsp.encode message in
            output_string stdout (Json_rpc.frame_header (String.length body));
            output_string stdout body;
            Stdlib.flush stdout)
          result.messages;
        match result.exit_code with Some code -> code | None -> loop ())
  in
  loop ()

let console =
  {
    write = (fun stream text -> output_string (channel stream) text);
    flush = (fun stream -> Stdlib.flush (channel stream));
    stderr_is_terminal = (fun () -> Unix.isatty Unix.stderr);
    use_binary_streams =
      (fun () ->
        set_binary_mode_in stdin true;
        set_binary_mode_out stdout true);
    serve_lsp;
  }

let () = exit (Cli.run ~reader:{ read } ~console Sys.argv)
