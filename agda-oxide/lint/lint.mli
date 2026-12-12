type code = Trailing_whitespace | Missing_final_newline | Visible_goal

type diagnostic = {
  code : code;
  start : int;  (** The byte offset of the reported range. *)
  length : int;
  line : int;
  column : int;  (** From 1, with tab stops every eight columns. *)
  message : string;
  fix : Fmt.edit option;  (** The formatter's exact edit, for style issues. *)
}

type report = {
  diagnostics : diagnostic list;
      (** The retained diagnostics, in source order. *)
  total : int;  (** Every issue found, including those not retained. *)
  omitted : int;
}

val inspect : ?max_diagnostics:int -> Lex.t -> report
(** Report formatting issues and visible goals, retaining at most
    [max_diagnostics]. Raises [Fmt.Invalid_source] for lexically invalid tokens
    and [Fmt.Resource_exhausted] past the formatter's edit limit. *)

val clean : report -> bool
(** No issue was found, whether or not its diagnostic was retained. *)
