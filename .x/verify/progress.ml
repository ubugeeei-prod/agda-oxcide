type mode = Rich | Compact

type t = {
  mode : mode;
  interactive : bool;
  write : string -> unit;
  stdout : Buffer.t;
  stderr : Buffer.t;
  mutable label : string;
  mutable started : float;
  mutable suites : int;
  mutable tests : int;
  mutable active : bool;
}

let create ~mode ~interactive ~write =
  {
    mode;
    interactive;
    write;
    stdout = Buffer.create 128;
    stderr = Buffer.create 128;
    label = "";
    started = 0.;
    suites = 0;
    tests = 0;
    active = false;
  }

let clear progress =
  if progress.active then (
    progress.write "\r\027[2K";
    progress.active <- false)

let safe text =
  String.map
    (fun byte -> if Char.code byte < 32 || byte = '\127' then ' ' else byte)
    text

let start progress label =
  clear progress;
  Buffer.clear progress.stdout;
  Buffer.clear progress.stderr;
  progress.label <- label;
  progress.started <- Unix.gettimeofday ();
  progress.suites <- 0;
  progress.tests <- 0;
  progress.write ("▶ " ^ label ^ "\n")

let line progress text =
  let text = String.trim text in
  match List.rev (String.split_on_char ' ' text) with
  | "passed" :: "cases" :: "named" :: count :: _ -> (
      match (int_of_string_opt count, String.index_opt text ':') with
      | Some count, Some colon
        when count >= 0 && count <= max_int - progress.tests ->
          progress.suites <- progress.suites + 1;
          progress.tests <- progress.tests + count;
          if progress.mode = Rich then (
            clear progress;
            progress.write
              (Printf.sprintf "  ✓ %-24s %3d tests\n"
                 (safe (String.sub text 0 colon))
                 count))
      | _ -> ())
  | _ ->
      if progress.mode = Rich then
        if String.starts_with ~prefix:"test: " text then (
          if progress.interactive then (
            clear progress;
            progress.write ("  · " ^ safe text);
            progress.active <- true))
        else if String.starts_with ~prefix:"Compiling " text then (
          clear progress;
          progress.write ("  · " ^ safe text ^ "\n"))

let feed progress stream chunk =
  let pending =
    if stream = Exec.Stdout then progress.stdout else progress.stderr
  in
  String.iter
    (fun byte ->
      if byte = '\n' then (
        line progress (Buffer.contents pending);
        Buffer.clear pending)
      else if Buffer.length pending < 4096 then Buffer.add_char pending byte)
    chunk

let finish progress =
  List.iter
    (fun pending ->
      if Buffer.length pending > 0 then (
        line progress (Buffer.contents pending);
        Buffer.clear pending))
    [ progress.stdout; progress.stderr ];
  clear progress;
  let detail =
    if progress.suites = 0 then ""
    else
      Printf.sprintf " · %d %s · %d tests" progress.suites
        (if progress.suites = 1 then "suite" else "suites")
        progress.tests
  in
  progress.write
    (Printf.sprintf "✓ %s%s · %.2fs\n" progress.label detail
       (max 0. (Unix.gettimeofday () -. progress.started)))

let fail progress =
  clear progress;
  progress.write ("✗ " ^ progress.label ^ "\n")
