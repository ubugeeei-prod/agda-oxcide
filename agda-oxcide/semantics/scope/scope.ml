module Names = Map.Make (String)

type associativity = Left | Right | Non
type fixity = { associativity : associativity; level : float }

type notation = {
  name : string;
  parts : string array;
  leading : bool;
  trailing : bool;
  fixity : fixity;
}

type 'a entry = { entity : 'a; fixity : fixity }

type 'a t = {
  names : 'a entry Names.t;
  modules : 'a t Names.t;
  parts : string list Names.t;
}

let default_fixity = { associativity = Non; level = 20.0 }
let empty = { names = Names.empty; modules = Names.empty; parts = Names.empty }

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

let add scope name entry =
  let parts =
    match notation name entry.fixity with
    | None -> scope.parts
    | Some notation ->
        Array.fold_left
          (fun parts part ->
            let existing =
              Option.value (Names.find_opt part parts) ~default:[]
            in
            if List.mem name existing then parts
            else Names.add part (name :: existing) parts)
          scope.parts notation.parts
  in
  { scope with names = Names.add name entry scope.names; parts }

let find scope name = Names.find_opt name scope.names
let remove scope name = { scope with names = Names.remove name scope.names }

let rec find_module scope = function
  | [] -> Some scope
  | name :: rest -> (
      match Names.find_opt name scope.modules with
      | Some inner -> find_module inner rest
      | None -> None)

(* Bind a module at a possibly qualified path, keeping sibling modules that
   share a prefix. The final component replaces any earlier binding. *)
let rec add_module scope path contents =
  match path with
  | [] -> contents
  | [ name ] -> { scope with modules = Names.add name contents scope.modules }
  | name :: rest ->
      let inner =
        Option.value (Names.find_opt name scope.modules) ~default:empty
      in
      {
        scope with
        modules = Names.add name (add_module inner rest contents) scope.modules;
      }

let fold_names scope initial action =
  Names.fold
    (fun name entry state -> action name entry state)
    scope.names initial

let fold_modules scope initial action =
  Names.fold
    (fun name contents state -> action name contents state)
    scope.modules initial

let map scope action =
  let rec go scope =
    {
      scope with
      names =
        Names.map
          (fun entry -> { entry with entity = action entry.entity })
          scope.names;
      modules = Names.map go scope.modules;
    }
  in
  go scope

(* Operators currently in scope that contain [part]. Shadowed or removed names
   leave stale index entries, so every candidate is confirmed by lookup. *)
let notations scope part =
  match Names.find_opt part scope.parts with
  | None -> []
  | Some names ->
      List.filter_map
        (fun name ->
          match Names.find_opt name scope.names with
          | Some entry -> notation name entry.fixity
          | None -> None)
        names

type 'atom token = Atom of 'atom | Part of 'atom * string * notation list

type 'atom tree =
  | Leaf of 'atom
  | Apply of 'atom tree * 'atom tree list
  | Operator of string * 'atom * 'atom tree list

exception No_parse

(* Precedence climbing over a classified atom sequence. Application binds
   tighter than every operator. Inner holes accept any expression. Candidates
   that share a first part are tried longest first, then in scope order. *)
let resolve (tokens : 'atom token array) =
  let count = Array.length tokens in
  let furthest = ref 0 in
  let fail position =
    if position > !furthest then furthest := position;
    raise No_parse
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
        match attempt () with
        | result -> result
        | exception No_parse -> first_success position rest)
  in
  let rec expression minimum position =
    let left, position = prefix position in
    infix minimum left position
  and infix minimum left position =
    if position >= count then (left, position)
    else
      let attempts =
        List.map
          (fun (notation : notation) () ->
            let arguments, next = tail notation position in
            let tree =
              Operator (notation.name, origin position, left :: arguments)
            in
            infix minimum tree next)
          (candidates position (fun notation ->
               notation.leading && notation.fixity.level >= minimum))
      in
      if attempts = [] then (left, position)
      else
        match first_success position attempts with
        | result -> result
        | exception No_parse -> (left, position)
  and tail (notation : notation) position =
    (* [position] is at the notation's first part. *)
    let arguments = ref [] in
    let position = ref (position + 1) in
    for index = 1 to Array.length notation.parts - 1 do
      let argument, next = expression neg_infinity !position in
      arguments := argument :: !arguments;
      if not (part_is next notation index) then fail next;
      position := next + 1
    done;
    if notation.trailing then (
      let minimum =
        if not notation.leading then notation.fixity.level
        else
          match notation.fixity.associativity with
          | Right -> notation.fixity.level
          | Left | Non -> Float.succ notation.fixity.level
      in
      let argument, next = expression minimum !position in
      arguments := argument :: !arguments;
      position := next);
    (List.rev !arguments, !position)
  and operator_at position select =
    first_success position
      (List.map
         (fun (notation : notation) () ->
           let arguments, next = tail notation position in
           (Operator (notation.name, origin position, arguments), next))
         (candidates position select))
  and closed position =
    (* A closed operator such as [[_]] is an atom of an application. *)
    operator_at position (fun notation ->
        (not notation.leading) && not notation.trailing)
  and prefix position =
    if position >= count then fail position
    else
      match tokens.(position) with
      | Atom atom -> application (Leaf atom) (position + 1)
      | Part _ -> (
          match closed position with
          | head, next -> application head next
          | exception No_parse ->
              operator_at position (fun notation ->
                  (not notation.leading) && notation.trailing))
  and application head position =
    let arguments = ref [] in
    let position = ref position in
    let running = ref true in
    while !running && !position < count do
      match tokens.(!position) with
      | Atom atom ->
          arguments := Leaf atom :: !arguments;
          incr position
      | Part _ -> (
          match closed !position with
          | argument, next ->
              arguments := argument :: !arguments;
              position := next
          | exception No_parse -> running := false)
    done;
    if !arguments = [] then (head, !position)
    else (Apply (head, List.rev !arguments), !position)
  in
  match expression neg_infinity 0 with
  | tree, position when position = count -> Ok tree
  | _, position -> Error (min (count - 1) (max position !furthest))
  | exception No_parse -> Error (min (count - 1) !furthest)
