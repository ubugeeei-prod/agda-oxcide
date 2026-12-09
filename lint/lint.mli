type code = Trailing_whitespace | Missing_final_newline | Visible_goal

type diagnostic = {
  code : code;
  start : int;
  length : int;
  line : int;
  column : int;
  message : string;
  fix : Format.edit option;
}

type report = { diagnostics : diagnostic list; total : int; omitted : int }

val inspect : ?max_diagnostics:int -> Lex.t -> report
val clean : report -> bool
