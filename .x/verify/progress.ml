type mode = Rich | Compact
type color = Auto | Always | Never

let color_enabled preference ~interactive ~no_color ~term =
  match preference with
  | Always -> true
  | Never -> false
  | Auto -> interactive && (not no_color) && term <> Some "dumb"

type t = {
  mode : mode;
  interactive : bool;
  color : bool;
  write : string -> unit;
  clock : unit -> float;
  stdout : Buffer.t;
  stderr : Buffer.t;
  mutable label : string;
  mutable started : float;
  mutable suites : int;
  mutable tests : int;
  mutable active : bool;
  mutable refreshed : float;
}

let create ?(clock = Unix.gettimeofday) ~mode ~interactive ~color ~write () =
  {
    mode;
    interactive;
    color;
    write;
    clock;
    stdout = Buffer.create 128;
    stderr = Buffer.create 128;
    label = "";
    started = 0.;
    suites = 0;
    tests = 0;
    active = false;
    refreshed = neg_infinity;
  }

let paint progress code text =
  if progress.color then "\027[" ^ code ^ "m" ^ text ^ "\027[0m" else text

let clear progress =
  if progress.active then (
    progress.write "\r\027[2K";
    progress.active <- false)

let safe text =
  String.map
    (fun byte -> if Char.code byte < 32 || byte = '\127' then ' ' else byte)
    text

let activity progress name =
  if progress.mode = Rich then
    let now = progress.clock () in
    if progress.interactive || now -. progress.refreshed >= 1. then (
      let prefix =
        Printf.sprintf "  · %d groups · %d tests passed · " progress.suites
          progress.tests
      in
      let label = safe name in
      let rec boundary index =
        if
          index > 0
          && index < String.length label
          && Char.code label.[index] land 0xc0 = 0x80
        then boundary (index - 1)
        else index
      in
      let label =
        String.sub label 0
          (boundary
             (min
                (max 0 (min 28 (72 - String.length prefix)))
                (String.length label)))
      in
      let status = prefix ^ label in
      if progress.interactive then (
        clear progress;
        progress.write (paint progress "36" status);
        progress.active <- true)
      else progress.write (status ^ "\n");
      progress.refreshed <- now)

let start progress label =
  clear progress;
  Buffer.clear progress.stdout;
  Buffer.clear progress.stderr;
  progress.label <- label;
  progress.started <- progress.clock ();
  progress.refreshed <- neg_infinity;
  progress.suites <- 0;
  progress.tests <- 0;
  progress.write (paint progress "1;34" ("▶ " ^ label) ^ "\n")

let line progress text =
  let text = String.trim text in
  match List.rev (String.split_on_char ' ' text) with
  | "passed" :: "cases" :: "named" :: count :: _ -> (
      match (int_of_string_opt count, String.index_opt text ':') with
      | Some count, Some colon
        when count >= 0 && count <= max_int - progress.tests ->
          progress.suites <- progress.suites + 1;
          progress.tests <- progress.tests + count;
          activity progress (String.sub text 0 colon)
      | _ -> ())
  | _ -> (
      if String.starts_with ~prefix:"test: " text && progress.interactive then
        match String.index_from_opt text 6 '/' with
        | Some finish ->
            activity progress (String.trim (String.sub text 6 (finish - 6)))
        | None -> ())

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
      Printf.sprintf " · %d %s · %d %s" progress.suites
        (if progress.suites = 1 then "group" else "groups")
        progress.tests
        (if progress.tests = 1 then "test" else "tests")
  in
  progress.write
    (paint progress "1;32"
       (Printf.sprintf "✓ %s%s · %.2fs" progress.label detail
          (max 0. (progress.clock () -. progress.started)))
    ^ "\n")

let fail progress =
  clear progress;
  progress.write (paint progress "1;31" ("✗ " ^ progress.label) ^ "\n")
