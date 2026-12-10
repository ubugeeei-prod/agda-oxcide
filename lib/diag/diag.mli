@@ portable

type severity = Error | Warning | Information
type mode = Rich | Compact | Json

type span = private {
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

val span :
  ?source:Source.t ->
  path:string ->
  start:int ->
  length:int ->
  line:int ->
  column:int ->
  unit ->
  span
(** Keep the original immutable source owner. Byte ranges are checked; no file
    is read by this library. Line and column are one-based source coordinates. *)

val render : ?color:bool -> ?max_bytes:int -> mode -> t -> string
(** Render the same diagnosis as a source-oriented report, one compact line, or
    schema-1 JSON. Rich excerpts highlight exact byte spans inline, so tabs and
    wide characters do not require terminal-width guesses. Control bytes are
    escaped. Source excerpts are bounded independently of source length.
    Oversized output is refused before publication. JSON retains complete fixes. *)
