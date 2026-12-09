type associativity = Left | Right | Non
type fixity = { associativity : associativity; level : float }

type notation = {
  name : string;
  parts : string array;
  leading : bool;
  trailing : bool;
  fixity : fixity;
}

exception Resource_exhausted

let default_fixity = { associativity = Non; level = 20.0 }

(* [_+_] has the single part [+] with a hole on each side; [if_then_else_]
   has three parts and only a trailing hole. Names without a hole, and names
   with an empty inner part, are not operators. *)
let notation name fixity =
  if name = "_" || not (String.contains name '_') then None
  else
    let pieces = String.split_on_char '_' name in
    let leading = List.hd pieces = "" in
    let trailing = List.nth pieces (List.length pieces - 1) = "" in
    let parts = List.filter (fun piece -> piece <> "") pieces in
    let holes = List.length pieces - 1 in
    let expected =
      List.length parts - 1
      + (if leading then 1 else 0)
      + if trailing then 1 else 0
    in
    if parts = [] || holes <> expected then None
    else Some { name; parts = Array.of_list parts; leading; trailing; fixity }

let holes notation =
  Array.length notation.parts
  - 1
  + (if notation.leading then 1 else 0)
  + if notation.trailing then 1 else 0

type 'atom token = Atom of 'atom | Part of 'atom * string * notation list

type 'atom tree =
  | Leaf of 'atom
  | Apply of 'atom tree * 'atom tree list
  | Operator of string * 'atom * 'atom tree list

exception No_parse

(* Precedence climbing over a classified atom sequence. Application binds
   tighter than every operator. Inner holes accept any expression. Candidates
   that share a first part are tried longest first, then in scope order. *)
let resolve ?(max_steps = 1_000_000) (tokens : 'atom token array) =
  if max_steps < 0 then invalid_arg "Mixfix.resolve: negative limit";
  let count = Array.length tokens in
  let furthest = ref 0 in
  let remaining = ref max_steps in
  let fail position =
    if position > !furthest then furthest := position;
    raise No_parse
  in
  (* Backtracking over candidates is bounded: every attempt costs a step. *)
  let spend () =
    if !remaining = 0 then raise Resource_exhausted;
    decr remaining
  in
  (* Is the token at [position] the [index]th part of [notation]? *)
  let part_is position (notation : notation) index =
    position < count
    &&
    match tokens.(position) with
    | Part (_, spelling, candidates) ->
        spelling = notation.parts.(index)
        && List.exists
             (fun (candidate : notation) -> candidate.name = notation.name)
             candidates
    | Atom _ -> false
  in
  let candidates position select =
    match tokens.(position) with
    | Atom _ -> []
    | Part (_, _, candidates) ->
        List.filter
          (fun notation -> select notation && part_is position notation 0)
          candidates
        |> List.stable_sort (fun (left : notation) (right : notation) ->
               compare (Array.length right.parts) (Array.length left.parts))
  in
  let origin position =
    match tokens.(position) with Part (atom, _, _) | Atom atom -> atom
  in
  let rec first_success position = function
    | [] -> fail position
    | attempt :: rest -> (
        spend ();
        match attempt () with
        | result -> result
        | exception No_parse -> first_success position rest)
  in
  let spelling position =
    if position >= count then None
    else
      match tokens.(position) with
      | Part (_, spelling, _) -> Some spelling
      | Atom _ -> None
  in
  (* [stop] is the name part that the enclosing operator is waiting for. A
     token with that spelling ends the current hole even when it could also
     continue it as an operator of its own. *)
  let stops stop position = stop <> None && spelling position = stop in
  (* [floor] is the level of the enclosing operator and [same] the only
     associativity an operator at exactly that level may have here. [last]
     is the operator just applied in this chain: another one at its level
     must also be left-associative. *)
  let admitted ~floor ~same ~last (notation : notation) =
    let level = notation.fixity.level in
    (level > floor
    || (level = floor && same = Some notation.fixity.associativity))
    &&
    match last with
    | Some (previous : notation)
      when previous.fixity.level = level && previous.trailing ->
        (* [a ∙ b ∘ c] at one level is only unambiguous to the left. After
           a postfix operator there is nothing to regroup. *)
        previous.fixity.associativity = Left
        && notation.fixity.associativity = Left
    | _ -> true
  in
  let rec expression ~stop ~floor ~same position =
    let left, position = prefix ~stop position in
    infix ~stop ~floor ~same ~last:None left position
  and infix ~stop ~floor ~same ~last left position =
    if position >= count || stops stop position then (left, position)
    else
      let attempts =
        List.map
          (fun (notation : notation) () ->
            let arguments, next = tail ~stop notation position in
            let tree =
              Operator (notation.name, origin position, left :: arguments)
            in
            infix ~stop ~floor ~same ~last:(Some notation) tree next)
          (candidates position (fun notation ->
               notation.leading && admitted ~floor ~same ~last notation))
      in
      if attempts = [] then (left, position)
      else
        match first_success position attempts with
        | result -> result
        | exception No_parse -> (left, position)
  and tail ~stop (notation : notation) position =
    (* [position] is at the notation's first part. *)
    inner ~stop notation 1 (position + 1) []
  and inner ~stop (notation : notation) index position arguments =
    if index < Array.length notation.parts then
      (* Prefer ending the hole at the awaited part; fall back to letting the
         hole's expression consume a token with the same spelling. *)
      let attempt awaited () =
        let argument, next =
          expression ~stop:awaited ~floor:neg_infinity ~same:None position
        in
        if not (part_is next notation index) then fail next;
        inner ~stop notation (index + 1) (next + 1) (argument :: arguments)
      in
      first_success position
        [ attempt (Some notation.parts.(index)); attempt None ]
    else if notation.trailing then
      (* The last operand admits tighter operators, and operators of the same
         level only to the right of a right-associative operator. *)
      let same =
        if notation.leading && notation.fixity.associativity = Right then
          Some Right
        else None
      in
      let argument, next =
        expression ~stop ~floor:notation.fixity.level ~same position
      in
      (List.rev (argument :: arguments), next)
    else (List.rev arguments, position)
  and operator_at ~stop position select =
    first_success position
      (List.map
         (fun (notation : notation) () ->
           let arguments, next = tail ~stop notation position in
           (Operator (notation.name, origin position, arguments), next))
         (candidates position select))
  and closed ~stop position =
    (* A closed operator such as [[_]] is an atom of an application. *)
    if stops stop position then fail position
    else
      operator_at ~stop position (fun notation ->
          (not notation.leading) && not notation.trailing)
  and prefix ~stop position =
    spend ();
    if position >= count || stops stop position then fail position
    else
      match tokens.(position) with
      | Atom atom -> application ~stop (Leaf atom) (position + 1)
      | Part _ -> (
          match closed ~stop position with
          | head, next -> application ~stop head next
          | exception No_parse ->
              operator_at ~stop position (fun notation ->
                  (not notation.leading) && notation.trailing))
  and application ~stop head position =
    let arguments = ref [] in
    let position = ref position in
    let running = ref true in
    while !running && !position < count do
      match tokens.(!position) with
      | Atom atom ->
          arguments := Leaf atom :: !arguments;
          incr position
      | Part _ -> (
          match closed ~stop !position with
          | argument, next ->
              arguments := argument :: !arguments;
              position := next
          | exception No_parse -> running := false)
    done;
    if !arguments = [] then (head, !position)
    else (Apply (head, List.rev !arguments), !position)
  in
  match expression ~stop:None ~floor:neg_infinity ~same:None 0 with
  | tree, position when position = count -> Ok tree
  | _, position -> Error (min (count - 1) (max position !furthest))
  | exception No_parse -> Error (min (count - 1) !furthest)
