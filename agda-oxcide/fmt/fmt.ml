type edit = { token : int; start : int; removed : int; inserted : string }

exception Invalid_source
exception Resource_exhausted

(* The length of a range once its trailing ASCII spaces and tabs are removed. *)
let without_trailing_blanks source ~start ~length =
  let kept = ref length in
  while
    !kept > 0
    && (source.[start + !kept - 1] = ' ' || source.[start + !kept - 1] = '\t')
  do
    decr kept
  done;
  !kept

let plan ?(max_edits = 100_000) tokens =
  if max_edits < 0 then invalid_arg "Fmt.plan: negative edit limit";
  if Lex.has_errors tokens then raise Invalid_source;
  let source = Source.bytes (Lex.source tokens) in
  let edits = ref [] in
  let count = ref 0 in
  let retained = ref 0 in
  let last = ref Lex.End in
  let add token start removed inserted =
    if !count = max_edits then raise Resource_exhausted;
    incr count;
    edits := { token; start; removed; inserted } :: !edits
  in
  for index = 0 to Lex.count tokens - 1 do
    let token = Lex.token tokens index in
    let next = (Lex.token tokens (index + 1)).#kind in
    let kept =
      if token.#kind = Lex.Whitespace && (next = Lex.Newline || next = Lex.End)
      then
        without_trailing_blanks source ~start:token.#start ~length:token.#length
      else token.#length
    in
    if kept < token.#length then
      add index (token.#start + kept) (token.#length - kept) "";
    retained := !retained + kept;
    if kept > 0 then last := token.#kind
  done;
  if !retained > 0 && !last <> Lex.Newline then
    add (Lex.count tokens) (String.length source) 0 "\n";
  List.rev !edits

(* Copy [source] once, replacing each planned range. The plan adds at most the
   final newline, so the output is at most one byte longer. *)
let apply source edits =
  if String.length source = Sys.max_string_length then raise Resource_exhausted;
  let build =
    Build.create ~initial_capacity:(String.length source)
      ~limit:(String.length source + 1)
  in
  let cursor = ref 0 in
  List.iter
    (fun edit ->
      Build.append_slice build source ~start:!cursor
        ~length:(edit.start - !cursor);
      Build.append build edit.inserted;
      cursor := edit.start + edit.removed)
    edits;
  Build.append_slice build source ~start:!cursor
    ~length:(String.length source - !cursor);
  Build.contents build

let render ?max_edits tokens =
  let edits = plan ?max_edits tokens in
  let source = Source.bytes (Lex.source tokens) in
  match edits with [] -> source | _ -> apply source edits
