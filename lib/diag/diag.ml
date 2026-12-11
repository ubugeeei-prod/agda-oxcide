type severity = Error | Warning | Information
type mode = Rich | Compact | Json

type span = {
  path : string;
  source : Source.t option;
  start : int;
  length : int;
  line : int;
  column : int;
}

type label = { span : span; message : string }
type fix = { span : span; replacement : string; message : string }

type t = {
  severity : severity;
  code : string;
  message : string;
  primary : label;
  related : label list;
  notes : string list;
  fixes : fix list;
}

exception Resource_exhausted

let span ?source ~path ~start ~length ~line ~column () =
  if start < 0 || length < 0 || line < 1 || column < 1 then
    invalid_arg "Diag.span: invalid location";
  (match source with
  | Some source
    when start > Source.length source || length > Source.length source - start
    ->
      invalid_arg "Diag.span: range outside its source"
  | _ -> ());
  { path; source; start; length; line; column }

let severity = function
  | Error -> "error"
  | Warning -> "warning"
  | Information -> "info"

(* Escape terminal controls and malformed bytes. Bidi overrides and isolates
   must not visually reorder a diagnostic. Valid Unicode spelling is retained. *)
let append_safe buffer text ~start ~length =
  let limit = start + length in
  let offset = ref start in
  while !offset < limit do
    let decoded = Utf8.decode text ~offset:!offset in
    let scalar = decoded.#scalar in
    if scalar < 0 || decoded.#width > limit - !offset then (
      Build.append buffer (Printf.sprintf "\\x%02X" (Char.code text.[!offset]));
      incr offset)
    else (
      if
        scalar < 32
        || (scalar >= 0x7f && scalar < 0xa0)
        || (scalar >= 0x202a && scalar <= 0x202e)
        || (scalar >= 0x2066 && scalar <= 0x2069)
      then Build.append buffer (Printf.sprintf "\\u{%X}" scalar)
      else Build.append_slice buffer text ~start:!offset ~length:decoded.#width;
      offset := !offset + decoded.#width)
  done

let clipped buffer text =
  let length = min 4096 (String.length text) in
  let length = ref length in
  while
    !length > 0
    && !length < String.length text
    && Char.code text.[!length] land 0xc0 = 0x80
  do
    decr length
  done;
  append_safe buffer text ~start:0 ~length:!length;
  if !length < String.length text then Build.append buffer "…"

let location buffer span =
  clipped buffer span.path;
  Build.append buffer (Printf.sprintf ":%d:%d" span.line span.column)

let excerpt buffer ~color (label : label) =
  match label.span.source with
  | None -> ()
  | Some source ->
      let bytes = Source.bytes source in
      let anchor = label.span.start in
      let first = ref anchor in
      while
        !first > max 0 (anchor - 192)
        && bytes.[!first - 1] <> '\n'
        && bytes.[!first - 1] <> '\r'
      do
        decr first
      done;
      while !first < anchor && Char.code bytes.[!first] land 0xc0 = 0x80 do
        incr first
      done;
      let last = ref anchor in
      while
        !last < min (String.length bytes) (anchor + 384)
        && bytes.[!last] <> '\n'
        && bytes.[!last] <> '\r'
      do
        incr last
      done;
      while
        !last > anchor
        && !last < String.length bytes
        && Char.code bytes.[!last] land 0xc0 = 0x80
      do
        decr last
      done;
      let marked = min !last (anchor + label.span.length) in
      Build.append buffer (Printf.sprintf "  %d │ " label.span.line);
      if !first > 0 && bytes.[!first - 1] <> '\n' && bytes.[!first - 1] <> '\r'
      then Build.append buffer "…";
      append_safe buffer bytes ~start:!first ~length:(anchor - !first);
      Build.append buffer (if color then "\027[1;4;31m" else "⟦");
      if marked = anchor then Build.append buffer "∅"
      else append_safe buffer bytes ~start:anchor ~length:(marked - anchor);
      Build.append buffer (if color then "\027[0m" else "⟧");
      append_safe buffer bytes ~start:marked ~length:(!last - marked);
      if
        !last < String.length bytes
        && bytes.[!last] <> '\n'
        && bytes.[!last] <> '\r'
      then Build.append buffer "…";
      if anchor + label.span.length > !last then
        Build.append buffer " (span continues)";
      Build.append buffer "\n";
      if label.message <> "" then (
        Build.append buffer "    ╰─ ";
        clipped buffer label.message;
        Build.append buffer "\n")

let json_text text =
  if String.length text > 1_048_576 then raise Resource_exhausted;
  if Utf8.valid text then Json.string text
  else (
    if String.length text > 524288 then raise Resource_exhausted;
    let digits = "0123456789abcdef" in
    let hex =
      String.init
        (2 * String.length text)
        (fun index ->
          let byte = Char.code text.[index / 2] in
          digits.[if index land 1 = 0 then byte lsr 4 else byte land 15])
    in
    Json.object_ [ ("encoding", Json.string "bytes"); ("hex", Json.string hex) ])

let json_location span =
  Json.object_
    [
      ("path", json_text span.path);
      ("start", Json.int span.start);
      ("length", Json.int span.length);
      ("line", Json.int span.line);
      ("column", Json.int span.column);
    ]

let json_label (label : label) =
  Json.object_
    [
      ("location", json_location label.span);
      ("message", json_text label.message);
    ]

let render ?(color = false) ?(max_bytes = 65536) mode diagnosis =
  if max_bytes < 0 || max_bytes > 1_048_576 then
    invalid_arg "Diag.render: output limit";
  try
    if mode = Json then (
      if max_bytes = 0 then raise Resource_exhausted;
      Json.render ~max_bytes:(max_bytes - 1)
        (Json.object_
           [
             ("schema", Json.int 1);
             ("severity", Json.string (severity diagnosis.severity));
             ("code", json_text diagnosis.code);
             ("message", json_text diagnosis.message);
             ("primary", json_label diagnosis.primary);
             ("related", Json.array (List.map json_label diagnosis.related));
             ("notes", Json.array (List.map json_text diagnosis.notes));
             ( "fixes",
               Json.array
                 (List.map
                    (fun (fix : fix) ->
                      Json.object_
                        [
                          ("location", json_location fix.span);
                          ("replacement", json_text fix.replacement);
                          ("message", json_text fix.message);
                        ])
                    diagnosis.fixes) );
           ])
      ^ "\n")
    else
      let buffer =
        Build.create ~initial_capacity:(min 1024 max_bytes) ~limit:max_bytes
      in
      (match mode with
      | Compact ->
          location buffer diagnosis.primary.span;
          Build.append buffer ": ";
          clipped buffer diagnosis.code;
          Build.append buffer ": ";
          clipped buffer diagnosis.message;
          Build.append buffer "\n"
      | Rich ->
          if color then Build.append buffer "\027[1;31m";
          Build.append buffer (severity diagnosis.severity);
          if color then Build.append buffer "\027[0m";
          Build.append buffer " · ";
          clipped buffer diagnosis.code;
          Build.append buffer ": ";
          clipped buffer diagnosis.message;
          Build.append buffer "\n  ╭─ ";
          location buffer diagnosis.primary.span;
          Build.append buffer "\n";
          excerpt buffer ~color diagnosis.primary;
          List.iter
            (fun (label : label) ->
              Build.append buffer "  ├─ related: ";
              location buffer label.span;
              Build.append buffer "\n";
              excerpt buffer ~color label)
            diagnosis.related;
          List.iter
            (fun note ->
              Build.append buffer "  ╰─ note: ";
              clipped buffer note;
              Build.append buffer "\n")
            diagnosis.notes;
          List.iter
            (fun (fix : fix) ->
              Build.append buffer "  ╰─ help: ";
              clipped buffer fix.message;
              let removes = String.length fix.replacement = 0 in
              Build.append buffer
                (if removes then "\n     remove " else "\n     replace ");
              location buffer fix.span;
              if not removes then (
                Build.append buffer " with ";
                clipped buffer fix.replacement);
              Build.append buffer "\n")
            diagnosis.fixes
      | Json -> assert false);
      Build.contents buffer
  with Invalid_argument _ | Json.Resource_exhausted ->
    raise Resource_exhausted
