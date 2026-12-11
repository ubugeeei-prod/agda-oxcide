type code = Trailing_whitespace | Missing_final_newline | Visible_goal

type diagnostic = {
  code : code;
  start : int;
  length : int;
  line : int;
  column : int;
  message : string;
  fix : Fmt.edit option;
}

type report = { diagnostics : diagnostic list; total : int; omitted : int }

let clean report = report.total = 0

(* The column of a byte offset within a token's line, counting one per scalar
   and advancing tabs to the next stop of eight. *)
let column_at source (token : Lex.token) offset =
  let position = ref token.#start in
  let column = ref token.#column in
  while !position < offset do
    let decoded = Utf8.decode source ~offset:!position in
    column :=
      !column + if decoded.#scalar = 9 then 8 - ((!column - 1) land 7) else 1;
    position := !position + decoded.#width
  done;
  !column

(* The formatter only inserts the final newline and only removes trailing
   blanks. *)
let style_issue (edit : Fmt.edit) =
  if edit.removed = 0 then (Missing_final_newline, "missing final newline")
  else (Trailing_whitespace, "trailing whitespace")

let inspect ?(max_diagnostics = 64) tokens =
  if max_diagnostics < 0 then
    invalid_arg "Lint.inspect: negative diagnostic limit";
  let edits = ref (Fmt.plan tokens) in
  let diagnostics = ref [] in
  let total = ref 0 in
  let source = Source.bytes (Lex.source tokens) in
  let add index code start length message fix =
    (if !total < max_diagnostics then
       let token = Lex.token tokens index in
       let column = column_at source token start in
       diagnostics :=
         { code; start; length; line = token.#line; column; message; fix }
         :: !diagnostics);
    incr total
  in
  for index = 0 to Lex.count tokens do
    (match !edits with
    | edit :: rest when edit.Fmt.token = index ->
        let code, message = style_issue edit in
        add index code edit.start edit.removed message (Some edit);
        edits := rest
    | _ -> ());
    let token = Lex.token tokens index in
    if token.#kind = Lex.Hole then
      add index Visible_goal token.#start token.#length "visible unsolved goal"
        None
  done;
  {
    diagnostics = List.rev !diagnostics;
    total = !total;
    omitted = max 0 (!total - max_diagnostics);
  }
