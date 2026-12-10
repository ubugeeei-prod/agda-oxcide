(** Line and branch coverage for OxCaml sources.

    [plan] divides an implementation into regions that run together and
    decisions whose outcomes are told apart. [instrument] makes each of them
    record that it ran, and [report] turns the record of a run into the lines
    and outcomes that nothing reached.

    Regions are found with the compiler's own parser, but the program is spliced
    from the original bytes, so syntax the printer might not reproduce is kept
    exactly. No line is added: a compiler position or a backtrace in the
    instrumented program names the line of the source. *)

type span = { start : int; stop : int }
(** Byte offsets, [start] inclusive and [stop] exclusive. *)

type shape =
  | Region  (** [(hit; e)]: counted when [e] starts. *)
  | Absent_else
      (** [e else (hit)] around the only arm of an [if] without [else]. *)
  | Left_false
      (** The left operand of [&&] was false, so the right is not run. *)
  | Left_true
      (** The left operand of [||] was true, so the right is not run. *)

type point = {
  id : int;  (** Its index in the record of a run, from 0 in each source. *)
  span : span;  (** The expression that is wrapped. *)
  shape : shape;
  outcome : string option;
      (** What was decided, when the point is one outcome of a decision. *)
  parent : int option;  (** The region that the point lies in. *)
  line : int;  (** From 1. *)
  column : int;  (** From 0, in bytes. *)
}

type plan = { points : point list; lines : (int * int) list }
(** The points in the order of their identifiers, and for each line that starts
    a computation, in ascending order, the region that runs it. *)

exception Syntax_error of string

val plan : string -> plan
(** The points of an implementation.

    A region is a function body, a computation at the top of a module, one arm
    of a decision, or what follows a step that may raise: the rest of a
    sequence, and the body of a [let] whose bound expression computes. The
    outcomes of a decision are the arms of [if], of [match], [function], and
    [try] with more than one case, the body of a loop, and both ways an [&&] or
    [||] can go. A line belongs to the region of the first expression that
    starts on it.

    Control never reaches [assert false] or a refuted case, so neither is
    counted. An expression or a binding marked [[\@no_coverage]] is left out
    with everything inside it. Raises [Syntax_error] when the source does not
    parse. *)

type instrumented = { text : string; regions : (int * span) list }
(** The program and, for each point kept, the bytes of its wrapper. *)

val variable : string
(** The environment variable that names the file a run appends its records to.
    Without it an instrumented program records nothing. *)

val instrument :
  key:string -> ?skip:(int -> bool) -> string -> plan -> instrumented
(** Wrap the points of a source that [skip] does not name. Points that do not
    nest properly inside the others are left out as well. When it exits, the
    program appends one record under [key], which must not contain a space or a
    line break. Without points to wrap the source is returned unchanged. *)

val record : string -> (string * string) option
(** The key and the hits of one line of a run's file, or [None] for a line that
    is not a whole record. *)

val union : string -> string -> string option
(** The hits of two records of one program taken together. [None] when the
    lengths differ, which means that they come from different programs. *)

type report = {
  lines : int;
  lines_hit : int;
  outcomes : int;
  outcomes_hit : int;
  missed_lines : int list;  (** Ascending. *)
  missed_outcomes : point list;  (** In the order of the source. *)
}

val report : plan -> instrumented -> hit:(int -> bool) -> report
(** Count what a run reached. Only the points that were wrapped count: a line
    whose region was left out belongs to the nearest region around it that was
    wrapped, and to none when there is no such region. *)

val ranges : int list -> (int * int) list
(** Ascending numbers as inclusive runs of consecutive numbers. *)
