type t = Atom of string | Group of t list

exception Error of { position : int; message : string }
exception Resource_exhausted

let is_space = function ' ' | '\t' | '\n' | '\r' -> true | _ -> false
let ends_atom = function '(' | ')' | ';' | '"' -> true | byte -> is_space byte

(* The values of the input in order. [stack] holds the reversed children of
   every group that is still open, outermost last; [current] holds those of
   the innermost. Nothing here recurses on the input. *)
let parse_many ?(max_depth = 256) ?(max_values = 1_000_000) text =
  let size = String.length text in
  let error position message = raise (Error { position; message }) in
  let values = ref 0 in
  let count () =
    if !values = max_values then raise Resource_exhausted;
    incr values
  in
  let quoted start =
    let output = Buffer.create 32 in
    let rec scan position =
      if position = size then error start "unterminated quoted atom"
      else
        match text.[position] with
        | '"' -> position + 1
        | '\\' ->
            if position + 1 = size then error position "incomplete escape";
            Buffer.add_char output text.[position + 1];
            scan (position + 2)
        | byte ->
            Buffer.add_char output byte;
            scan (position + 1)
    in
    let next = scan (start + 1) in
    (Atom (Buffer.contents output), next)
  in
  let rec bare position =
    if position < size && not (ends_atom text.[position]) then
      bare (position + 1)
    else position
  in
  let rec comment position =
    if position < size && text.[position] <> '\n' then comment (position + 1)
    else position
  in
  let rec run stack opened depth current position =
    if position = size then
      match opened with
      | [] -> List.rev current
      | start :: _ -> error start "unclosed group"
    else
      match text.[position] with
      | byte when is_space byte -> run stack opened depth current (position + 1)
      | ';' -> run stack opened depth current (comment position)
      | '(' ->
          if depth = max_depth then raise Resource_exhausted;
          count ();
          run (current :: stack) (position :: opened) (depth + 1) []
            (position + 1)
      | ')' -> (
          match (stack, opened) with
          | outer :: stack, _ :: opened ->
              run stack opened (depth - 1)
                (Group (List.rev current) :: outer)
                (position + 1)
          | _ -> error position "unexpected closing parenthesis")
      | '"' ->
          count ();
          let atom, next = quoted position in
          run stack opened depth (atom :: current) next
      | _ ->
          count ();
          let next = bare position in
          run stack opened depth
            (Atom (String.sub text position (next - position)) :: current)
            next
  in
  run [] [] 0 [] 0

let parse ?max_depth ?max_values text =
  match parse_many ?max_depth ?max_values text with
  | [ value ] -> value
  | [] -> raise (Error { position = String.length text; message = "no value" })
  | _ :: _ :: _ ->
      raise (Error { position = 0; message = "more than one value" })
