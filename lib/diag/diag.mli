@@ portable

(** Diagnoses located by source spans, with related labels, notes, and fixes,
    and their bounded renderings. *)

type severity = Error | Warning | Information

type mode =
  | Rich  (** A source-oriented report with excerpts, notes, and fixes. *)
  | Compact  (** One line: location, code, and message. *)
  | Json  (** One schema-1 object. *)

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
(** Replace the bytes of [span]. An empty replacement removes them. *)

type t = {
  severity : severity;
  code : string;  (** A stable category. *)
  message : string;
  primary : label;
  related : label list;
  notes : string list;
  fixes : fix list;
}

val render : ?color:bool -> ?max_bytes:int -> mode -> t -> string
(** Render the same diagnosis as a source-oriented report, one compact line, or
    schema-1 JSON. Rich excerpts highlight exact byte spans inline, so tabs and
    wide characters do not require terminal-width guesses. Control bytes are
    escaped. Source excerpts are bounded independently of source length.
    Oversized output is refused before publication. JSON retains complete fixes. *)

exception Resource_exhausted
(** The rendered report or a field of it exceeds its byte budget. *)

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
