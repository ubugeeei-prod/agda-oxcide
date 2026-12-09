open Test_support

let fixity associativity level = { Scope.associativity; level }
let entry ?(fixity = Scope.default_fixity) entity = { Scope.entity; fixity }

let scope_with operators =
  List.fold_left
    (fun scope (name, fixity) -> Scope.add scope name (entry ~fixity name))
    Scope.empty operators

(* Classify words the way the elaborator does: bound names are atoms, the
   remaining words that are parts of operators in scope are operator parts. *)
let tokens scope words =
  Array.of_list
    (List.map
       (fun word ->
         if Scope.find scope word <> None then Scope.Atom word
         else
           match Scope.notations scope word with
           | [] -> Scope.Atom word
           | notations -> Scope.Part (word, word, notations))
       words)

let rec show = function
  | Scope.Leaf atom -> atom
  | Scope.Apply (head, arguments) ->
      "(" ^ String.concat " " (show head :: List.map show arguments) ^ ")"
  | Scope.Operator (name, _, arguments) ->
      "[" ^ String.concat " " (name :: List.map show arguments) ^ "]"

let resolve scope text =
  match Scope.resolve (tokens scope (String.split_on_char ' ' text)) with
  | Ok tree -> show tree
  | Error position -> "error at " ^ string_of_int position

let arithmetic =
  scope_with
    [
      ("_+_", fixity Scope.Left 6.0);
      ("_*_", fixity Scope.Left 7.0);
      ("_∷_", fixity Scope.Right 5.0);
      ("_≡_", fixity Scope.Non 4.0);
      ("¬_", fixity Scope.Non 3.0);
      ("-_", fixity Scope.Non 8.0);
      ("if_then_else_", fixity Scope.Non 0.0);
      ("[_]", Scope.default_fixity);
      ("_!", fixity Scope.Non 9.0);
    ]

let names_split_into_parts_and_holes () =
  (match Scope.notation "if_then_else_" Scope.default_fixity with
  | Some notation ->
      require (notation.parts = [| "if"; "then"; "else" |]) "wrong parts";
      require ((not notation.leading) && notation.trailing) "wrong holes"
  | None -> fail "a mixfix name was not an operator");
  (match Scope.notation "_+_" Scope.default_fixity with
  | Some notation ->
      require (notation.parts = [| "+" |]) "wrong infix part";
      require (notation.leading && notation.trailing) "wrong infix holes"
  | None -> fail "an infix name was not an operator");
  List.iter
    (fun name ->
      require
        (Scope.notation name Scope.default_fixity = None)
        (name ^ " was treated as an operator"))
    [ "_"; "plain"; "a__b" ]

let precedence_and_associativity_group_operands () =
  equal_string ~expected:"[_+_ a [_*_ b c]]" (resolve arithmetic "a + b * c");
  equal_string ~expected:"[_+_ [_*_ a b] c]" (resolve arithmetic "a * b + c");
  equal_string ~expected:"[_+_ [_+_ a b] c]" (resolve arithmetic "a + b + c");
  equal_string ~expected:"[_∷_ a [_∷_ b c]]" (resolve arithmetic "a ∷ b ∷ c");
  equal_string ~expected:"[_≡_ [_+_ a b] [_∷_ c d]]"
    (resolve arithmetic "a + b ≡ c ∷ d")

let application_binds_tighter_than_operators () =
  equal_string ~expected:"[_+_ (f a b) (g c)]"
    (resolve arithmetic "f a b + g c");
  equal_string ~expected:"(f a)" (resolve arithmetic "f a");
  equal_string ~expected:"a" (resolve arithmetic "a")

let prefix_postfix_and_closed_operators_resolve () =
  equal_string ~expected:"[¬_ [_≡_ a b]]" (resolve arithmetic "¬ a ≡ b");
  equal_string ~expected:"[_+_ [-_ a] b]" (resolve arithmetic "- a + b");
  equal_string ~expected:"[_+_ [_! a] b]" (resolve arithmetic "a ! + b");
  equal_string ~expected:"(f [[_] [_+_ a b]] c)"
    (resolve arithmetic "f [ a + b ] c");
  equal_string ~expected:"[if_then_else_ c [_+_ a b] d]"
    (resolve arithmetic "if c then a + b else d")

let unparsable_sequences_are_errors () =
  require
    (String.starts_with ~prefix:"error" (resolve arithmetic "a +"))
    "a missing operand parsed";
  require
    (String.starts_with ~prefix:"error" (resolve arithmetic "if c then a"))
    "an incomplete mixfix operator parsed";
  require
    (String.starts_with ~prefix:"error" (resolve arithmetic "+ a"))
    "an infix operator without a left operand parsed"

let bound_names_are_never_operator_parts () =
  (* A name in scope wins over an operator part with the same spelling. *)
  let scope = Scope.add arithmetic "+" (entry "+") in
  equal_string ~expected:"(a + b)" (resolve scope "a + b")

let namespaces_shadow_and_nest () =
  let scope = Scope.add Scope.empty "x" (entry 1) in
  let scope = Scope.add scope "x" (entry 2) in
  (match Scope.find scope "x" with
  | Some { entity = 2; _ } -> ()
  | _ -> fail "a later binding did not shadow");
  let inner = Scope.add Scope.empty "y" (entry 3) in
  let scope = Scope.add_module scope [ "A"; "B" ] inner in
  let scope = Scope.add_module scope [ "A"; "C" ] Scope.empty in
  (match Scope.find_module scope [ "A"; "B" ] with
  | Some found ->
      require (Scope.find found "y" <> None) "nested name is missing"
  | None -> fail "a sibling module replaced its neighbour");
  require
    (Scope.find_module scope [ "A"; "D" ] = None)
    "an unknown module resolved";
  let doubled = Scope.map scope (fun value -> value * 2) in
  match Scope.find doubled "x" with
  | Some { entity = 4; _ } -> ()
  | _ -> fail "mapping did not reach the entity"

let removed_operators_leave_no_notation () =
  let scope = Scope.remove arithmetic "_+_" in
  require (Scope.notations scope "+" = []) "a removed operator still parses";
  equal_int ~expected:1 (List.length (Scope.notations arithmetic "+"))

let () =
  run "scope"
    [
      case "names split into parts and holes" names_split_into_parts_and_holes;
      case "precedence and associativity group operands"
        precedence_and_associativity_group_operands;
      case "application binds tighter than operators"
        application_binds_tighter_than_operators;
      case "prefix, postfix, and closed operators resolve"
        prefix_postfix_and_closed_operators_resolve;
      case "unparsable sequences are errors" unparsable_sequences_are_errors;
      case "bound names are never operator parts"
        bound_names_are_never_operator_parts;
      case "namespaces shadow and nest" namespaces_shadow_and_nest;
      case "removed operators leave no notation"
        removed_operators_leave_no_notation;
    ]
