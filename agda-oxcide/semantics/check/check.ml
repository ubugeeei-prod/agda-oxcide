type t = { syntax : Parse.t; session : Elab.session }

type import_error = Elab.import_error =
  | Import_limit of string
  | Import_read of string

type import = Elab.import =
  | Missing
  | Loaded of string * Source.t
  | Refused of import_error

type loader = Elab.loader

type kind =
  | Lexical
  | Syntax
  | Typing
  | Resource
  | Import_error of import_error

type diagnostic = {
  kind : kind;
  source : Source.t option;
  file : string option;
  start : int;
  length : int;
  line : int;
  column : int;
  message : string;
}

let declarations result = Elab.definitions result.session
let syntax result = result.syntax
let remaining_steps result = Core.remaining_steps (Elab.core result.session)

module Hir = struct
  let source_bytes result =
    Source.length (Lex.source (Parse.tokens result.syntax))

  let module_name result =
    match Parse.header result.syntax with
    | None -> None
    | Some (name, _) ->
        let tokens = Parse.tokens result.syntax in
        let first = Lex.token tokens name.first in
        let last = Lex.token tokens name.last in
        Some
          ( Source.bytes (Lex.source tokens),
            first.#start,
            last.#start + last.#length - first.#start )

  let first_definition = Core.erased + 1
  let core result = Elab.core result.session
  let global_count result = Core.global_count (core result)
  let global_name result id = (Core.global (core result) id).name

  let definition result id =
    let entry = Core.global (core result) id in
    (entry.type_, entry.definition)

  let meta result id =
    let core = core result in
    if id < 0 || id >= Core.meta_count core then
      invalid_arg "Check.Hir.meta: invalid index";
    let meta = core.Core.metas.(id) in
    (meta.origin, meta.frozen, meta.kept, meta.solution)
end

(* Used only on a lexical failure, once per request. Normal checking reads the
   positions already stored on tokens. Byte offsets remain the diagnostic origin. *)
let location source offset =
  let bytes = Source.bytes source in
  let position = ref 0 in
  let line = ref 1 in
  let column = ref 1 in
  while !position < offset do
    let decoded = Utf8.decode bytes ~offset:!position in
    if decoded.#scalar = 13 || decoded.#scalar = 10 then (
      incr line;
      column := 1;
      if
        decoded.#scalar = 13
        && !position + 1 < offset
        && bytes.[!position + 1] = '\n'
      then incr position)
    else if decoded.#scalar = 9 then
      column := !column + 8 - ((!column - 1) land 7)
    else if !position <> 0 || decoded.#scalar <> 0xfeff then incr column;
    position := !position + decoded.#width
  done;
  (!line, !column)

let at_token tokens kind index message =
  let token = Lex.token tokens index in
  Error
    {
      kind;
      source = Some (Lex.source tokens);
      file = None;
      start = token.#start;
      length = token.#length;
      line = token.#line;
      column = token.#column;
      message;
    }

let lexical_message = function
  | Lex.Invalid_utf8 -> "invalid UTF-8 byte sequence"
  | Lex.Control_character -> "unexpected control character"
  | Lex.Invalid_name -> "invalid Agda name"
  | Lex.Unterminated_comment -> "unterminated block comment"
  | Lex.Unterminated_literal -> "unterminated literal"
  | Lex.Unterminated_hole -> "unterminated goal"

let lexical_diagnostic tokens =
  match Lex.diagnostics tokens with
  | diagnostic :: _ ->
      let line, column = location (Lex.source tokens) diagnostic.start in
      Some
        {
          kind = Lexical;
          source = Some (Lex.source tokens);
          file = None;
          start = diagnostic.start;
          length = diagnostic.length;
          line;
          column;
          message = lexical_message diagnostic.error;
        }
  | [] when Lex.has_errors tokens ->
      Some
        {
          kind = Lexical;
          source = Some (Lex.source tokens);
          file = None;
          start = 0;
          length = 0;
          line = 1;
          column = 1;
          message = "source contains lexical errors";
        }
  | [] -> None

let exhausted () =
  Error
    {
      kind = Resource;
      source = None;
      file = None;
      start = 0;
      length = 0;
      line = 1;
      column = 1;
      message = "checking resource budget exhausted";
    }

let guard action =
  try action ()
  with
  | Lex.Resource_exhausted _ | Parse.Resource_exhausted
  | Core.Resource_exhausted _ | Stack_overflow | Out_of_memory
  ->
    exhausted ()

let scan ?max_bytes source = guard (fun () -> Ok (Lex.scan ?max_bytes source))

let parse tokens =
  guard (fun () ->
      match lexical_diagnostic tokens with
      | Some diagnostic -> Error diagnostic
      | None -> (
          try Ok (Parse.parse tokens)
          with Parse.Error diagnostic ->
            at_token tokens Syntax diagnostic.token diagnostic.message))

(* Builtin modules come from the embedded library unless a loader overrides
   them. No file is read unless the caller supplies a loader that does. *)
let embedded name =
  match Library.find name with
  | Some text -> Loaded ("<builtin>/" ^ name, Source.of_string text)
  | None -> Missing

let from_syntax ?(max_steps = 100_000_000) ?solve ?(path = "<source>")
    ?(load = fun _ -> Missing) syntax =
  let tokens = Parse.tokens syntax in
  guard (fun () ->
      match lexical_diagnostic tokens with
      | Some diagnostic -> Error diagnostic
      | None -> (
          let load name =
            match load name with
            | Missing -> embedded name
            | (Loaded _ | Refused _) as reply -> reply
          in
          let session = Elab.session ~max_steps ?solve () in
          try
            Elab.check session ~load ~path syntax;
            Ok { syntax; session }
          with
          | Elab.Import_failed failure ->
              let file, message =
                match failure with
                | Import_limit path ->
                    (Some path, "source byte budget exhausted")
                | Import_read message -> (None, message)
              in
              Error
                {
                  kind = Import_error failure;
                  file;
                  message;
                  source = None;
                  start = 0;
                  length = 0;
                  line = 1;
                  column = 1;
                }
          | Elab.Error diagnostic ->
              Error
                {
                  kind = Typing;
                  source = Some diagnostic.source;
                  file =
                    (if String.equal diagnostic.path path then None
                     else Some diagnostic.path);
                  start = diagnostic.start;
                  length = diagnostic.length;
                  line = diagnostic.line;
                  column = diagnostic.column;
                  message = diagnostic.message;
                }
          | Core.Internal message ->
              Error
                {
                  kind = Typing;
                  source = Some (Lex.source tokens);
                  file = None;
                  start = 0;
                  length = 0;
                  line = 1;
                  column = 1;
                  message = "internal error: " ^ message;
                }))

let run ?max_bytes ?max_steps ?solve ?path ?load source =
  Result.bind (scan ?max_bytes source) (fun tokens ->
      Result.bind (parse tokens) (from_syntax ?max_steps ?solve ?path ?load))
