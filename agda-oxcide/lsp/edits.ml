(* Requests answered with text edits: formatting and checked proof actions. *)

open Wire

let checked_tool = function
  | Ok value -> value
  | Error (error : Check.diagnostic) ->
      raise
        (Request_error
           ( (if error.kind = Check.Resource then -32001 else -32803),
             bounded_text error.message ))

let formatting_document document value =
  let options = require_object (required value "options") in
  if integer (required options "tabSize") <= 0 then
    invalid "tabSize must be positive";
  (match required options "insertSpaces" with
  | Json.Bool _ -> ()
  | _ -> invalid "expected insertSpaces boolean");
  document

let formatting document =
  let edits = checked_tool (Workspace.fmt document) in
  if List.length edits > 4096 then resource ();
  Json.array
    (List.map
       (fun (edit : Fmt.edit) ->
         object_
           [
             ("range", range document edit.start edit.removed);
             ("newText", Json.string edit.inserted);
           ])
       edits)

type selected_range = {
  first_line : int;
  first_column : int;
  last_line : int;
  last_column : int;
}

let selected_range value =
  let value = require_object value in
  let position name =
    let value = require_object (required value name) in
    let line = integer (required value "line") in
    let column = integer (required value "character") in
    if line < 0 || column < 0 then invalid "negative editor position";
    (line, column)
  in
  let first_line, first_column = position "start" in
  let last_line, last_column = position "end" in
  if
    first_line > last_line
    || (first_line = last_line && first_column > last_column)
  then invalid "reversed editor range";
  { first_line; first_column; last_line; last_column }

let touches document selection (token : Lex.token) =
  let index = Workspace.positions document in
  let first = Index.position index ~offset:token.#start in
  let last = Index.position index ~offset:(token.#start + token.#length) in
  let before left_line left_column right_line right_column =
    left_line < right_line
    || (left_line = right_line && left_column < right_column)
  in
  if
    selection.first_line = selection.last_line
    && selection.first_column = selection.last_column
  then
    not
      (before selection.last_line selection.last_column first.#line
         first.#character
      || before last.#line last.#character selection.first_line
           selection.first_column)
  else
    before first.#line first.#character selection.last_line
      selection.last_column
    && before selection.first_line selection.first_column last.#line
         last.#character

let wants_quickfix context =
  let context = require_object context in
  (match required context "diagnostics" with
  | Json.Array _ -> ()
  | _ -> invalid "expected diagnostics array");
  match Json.object_member context "only" with
  | None -> true
  | Some (Json.Array kinds) ->
      List.fold_left
        (fun accepts kind ->
          let kind = text kind in
          accepts || kind = "" || kind = "quickfix")
        false kinds
  | _ -> invalid "expected code action kinds array"

type code_actions = Skip | Quickfix of selected_range

let parse_code_actions value =
  let selection = selected_range (required value "range") in
  if wants_quickfix (required value "context") then Quickfix selection else Skip

let proof_actions ?(prove @ local = Workspace.prove) document = function
  | Skip -> Json.array []
  | Quickfix selection -> (
      match prove document with
      | Error error when error.kind = Check.Resource -> resource ()
      | Error _ -> Json.array []
      | Ok result ->
          let tokens = Parse.tokens (Check.syntax result.checked) in
          if
            not
              (List.exists
                 (fun (solution : Prove.solution) ->
                   touches document selection (Lex.token tokens solution.token))
                 result.solutions)
          then Json.array []
          else
            let remaining = ref (1024 * 1024) in
            let edits =
              List.map
                (fun (solution : Prove.solution) ->
                  if String.length solution.replacement > !remaining then
                    resource ();
                  remaining := !remaining - String.length solution.replacement;
                  let token = Lex.token tokens solution.token in
                  object_
                    [
                      ("range", range document token.#start token.#length);
                      ("newText", Json.string solution.replacement);
                    ])
                result.solutions
            in
            let document_edit =
              object_
                [
                  ( "textDocument",
                    object_
                      [
                        ("uri", Json.string (Workspace.uri document));
                        ("version", Json.int (Workspace.version document));
                      ] );
                  ("edits", Json.array edits);
                ]
            in
            Json.array
              [
                object_
                  [
                    ("title", Json.string "Fill checked goals in this document");
                    ("kind", Json.string "quickfix");
                    ( "edit",
                      object_
                        [ ("documentChanges", Json.array [ document_edit ]) ] );
                  ];
              ])
