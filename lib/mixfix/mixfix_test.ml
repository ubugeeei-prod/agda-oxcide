open Test_support

let fixity associativity level = { Mixfix.associativity; level }

let operators =
  [
    ("_+_", fixity Mixfix.Left 6.0);
    ("_*_", fixity Mixfix.Left 7.0);
    ("_∷_", fixity Mixfix.Right 5.0);
    ("_≡_", fixity Mixfix.Non 4.0);
    ("¬_", fixity Mixfix.Non 3.0);
    ("-_", fixity Mixfix.Non 8.0);
    ("if_then_else_", fixity Mixfix.Non 0.0);
    ("if_then_", fixity Mixfix.Non 0.0);
    ("[_]", Mixfix.default_fixity);
    ("⟨_,_⟩", Mixfix.default_fixity);
    ("_!", fixity Mixfix.Non 9.0);
    ("_[_]≔_", fixity Mixfix.Left 6.0);
    ("_,_↦_", fixity Mixfix.Right 5.0);
    ("_↦_", Mixfix.default_fixity);
  ]

let notations =
  List.filter_map (fun (name, fixity) -> Mixfix.notation name fixity) operators

(* A word is a part when some operator has it as a name part. *)
let tokens ?(bound = []) words =
  Array.of_list
    (List.map
       (fun word ->
         let candidates =
           List.filter
             (fun (notation : Mixfix.notation) ->
               Array.exists (String.equal word) notation.parts)
             notations
         in
         if candidates = [] || List.mem word bound then Mixfix.Atom word
         else Mixfix.Part (word, word, candidates))
       words)

let rec show = function
  | Mixfix.Leaf atom -> atom
  | Mixfix.Apply (head, arguments) ->
      "(" ^ String.concat " " (show head :: List.map show arguments) ^ ")"
  | Mixfix.Operator (name, _, arguments) ->
      "[" ^ String.concat " " (name :: List.map show arguments) ^ "]"

let resolve ?bound text =
  match Mixfix.resolve (tokens ?bound (String.split_on_char ' ' text)) with
  | Ok tree -> show tree
  | Error position -> "error at " ^ string_of_int position

let names_split_into_parts_and_holes () =
  let parts name =
    match Mixfix.notation name Mixfix.default_fixity with
    | Some notation ->
        ( Array.to_list notation.parts,
          notation.leading,
          notation.trailing,
          Mixfix.holes notation )
    | None -> failf "%s is not an operator" name
  in
  require (parts "_+_" = ([ "+" ], true, true, 2)) "infix";
  require
    (parts "if_then_else_" = ([ "if"; "then"; "else" ], false, true, 3))
    "mixfix";
  require (parts "[_]" = ([ "["; "]" ], false, false, 1)) "closed";
  require (parts "_!" = ([ "!" ], true, false, 1)) "postfix";
  require (parts "¬_" = ([ "¬" ], false, true, 1)) "prefix";
  require (parts "_[_]≔_" = ([ "["; "]≔" ], true, true, 3)) "inner holes";
  List.iter
    (fun name ->
      require
        (Mixfix.notation name Mixfix.default_fixity = None)
        (name ^ " was treated as an operator"))
    [ "_"; "plain"; "a__b"; "__"; "" ]

let precedence_and_associativity_group_operands () =
  equal_string ~expected:"[_+_ a [_*_ b c]]" (resolve "a + b * c");
  equal_string ~expected:"[_+_ [_*_ a b] c]" (resolve "a * b + c");
  equal_string ~expected:"[_+_ [_+_ a b] c]" (resolve "a + b + c");
  equal_string ~expected:"[_∷_ a [_∷_ b c]]" (resolve "a ∷ b ∷ c");
  equal_string ~expected:"[_≡_ [_+_ a b] [_∷_ c d]]" (resolve "a + b ≡ c ∷ d");
  equal_string ~expected:"[_+_ [_*_ a b] [_*_ c d]]" (resolve "a * b + c * d")

let application_binds_tighter_than_operators () =
  equal_string ~expected:"[_+_ (f a b) (g c)]" (resolve "f a b + g c");
  equal_string ~expected:"(f a)" (resolve "f a");
  equal_string ~expected:"a" (resolve "a")

let prefix_postfix_and_closed_operators_resolve () =
  equal_string ~expected:"[¬_ [_≡_ a b]]" (resolve "¬ a ≡ b");
  equal_string ~expected:"[_+_ [-_ a] b]" (resolve "- a + b");
  equal_string ~expected:"[_+_ [_! a] b]" (resolve "a ! + b");
  equal_string ~expected:"(f [[_] [_+_ a b]] c)" (resolve "f [ a + b ] c");
  equal_string ~expected:"([[_] f] a)" (resolve "[ f ] a");
  equal_string ~expected:"[⟨_,_⟩ [_+_ a b] c]" (resolve "⟨ a + b , c ⟩")

let general_mixfix_operators_resolve () =
  equal_string ~expected:"[if_then_else_ c [_+_ a b] d]"
    (resolve "if c then a + b else d");
  equal_string ~expected:"[if_then_ c a]" (resolve "if c then a");
  equal_string ~expected:"[if_then_else_ c [if_then_else_ d a b] e]"
    (resolve "if c then if d then a else b else e");
  equal_string ~expected:"[_[_]≔_ xs i [_*_ v w]]" (resolve "xs [ i ]≔ v * w");
  equal_string ~expected:"[_+_ [_[_]≔_ xs i v] w]" (resolve "xs [ i ]≔ v + w")

let a_part_shared_with_an_inner_operator_ends_the_hole () =
  (* [↦] is both the second part of [_,_↦_] and the operator [_↦_]. *)
  equal_string ~expected:"[_,_↦_ Γ k v]" (resolve "Γ , k ↦ v");
  equal_string ~expected:"[_↦_ k v]" (resolve "k ↦ v");
  equal_string ~expected:"[_,_↦_ Γ [_+_ a k] v]" (resolve "Γ , a + k ↦ v");
  equal_string ~expected:"[_,_↦_ Γ [[_] [_↦_ k w]] v]"
    (resolve "Γ , [ k ↦ w ] ↦ v");
  equal_string ~expected:"[_∷_ [_↦_ k v] Γ]" (resolve "k ↦ v ∷ Γ")

let one_level_needs_one_associativity () =
  (* Non-associative operators do not chain. *)
  require
    (String.starts_with ~prefix:"error" (resolve "a ≡ b ≡ c"))
    "a non-associative chain parsed";
  (* Left and right associativity do not mix at one level. *)
  let mixed =
    notations
    @ List.filter_map
        (fun (name, fixity) -> Mixfix.notation name fixity)
        [ ("_⊕_", fixity Mixfix.Left 5.0) ]
  in
  let resolve_mixed text =
    let tokens =
      Array.of_list
        (List.map
           (fun word ->
             match
               List.filter
                 (fun (notation : Mixfix.notation) ->
                   Array.exists (String.equal word) notation.parts)
                 mixed
             with
             | [] -> Mixfix.Atom word
             | candidates -> Mixfix.Part (word, word, candidates))
           (String.split_on_char ' ' text))
    in
    match Mixfix.resolve tokens with Ok tree -> show tree | Error _ -> "error"
  in
  equal_string ~expected:"error" (resolve_mixed "a ∷ b ⊕ c");
  equal_string ~expected:"error" (resolve_mixed "a ⊕ b ∷ c");
  equal_string ~expected:"[_⊕_ [_⊕_ a b] c]" (resolve_mixed "a ⊕ b ⊕ c");
  (* Postfix operators chain: there is only one way to group them. *)
  equal_string ~expected:"[_! [_! a]]" (resolve "a ! !");
  equal_string ~expected:"[_[_]≔_ [_[_]≔_ xs i v] j w]"
    (resolve "xs [ i ]≔ v [ j ]≔ w")

let unparsable_sequences_report_how_far_they_got () =
  equal_string ~expected:"error at 1" (resolve "a +");
  equal_string ~expected:"error at 0" (resolve "+ a");
  equal_string ~expected:"error at 2" (resolve "a + +");
  require
    (String.starts_with ~prefix:"error" (resolve "⟨ a , b"))
    "an unclosed operator parsed";
  match Mixfix.resolve [||] with
  | Error 0 | Error -1 -> ()
  | _ -> fail "an empty sequence parsed"

let bound_names_are_never_operator_parts () =
  equal_string ~expected:"(a + b)" (resolve ~bound:[ "+" ] "a + b")

let backtracking_is_bounded () =
  let words =
    List.init 200 (fun index -> if index mod 2 = 0 then "a" else "+")
  in
  raises ~expected:"Mixfix.Resource_exhausted"
    ~matches:(function Mixfix.Resource_exhausted -> true | _ -> false)
    (fun () -> ignore (Mixfix.resolve ~max_steps:10 (tokens words)));
  invalid_argument (fun () -> ignore (Mixfix.resolve ~max_steps:(-1) [||]));
  (* A long chain stays linear in practice. *)
  match Mixfix.resolve ~max_steps:10_000 (tokens (words @ [ "a" ])) with
  | Ok _ -> ()
  | Error _ -> fail "a long left-associative chain did not parse"

let () =
  run "mixfix"
    [
      case "names split into parts and holes" names_split_into_parts_and_holes;
      case "precedence and associativity group operands"
        precedence_and_associativity_group_operands;
      case "application binds tighter than operators"
        application_binds_tighter_than_operators;
      case "prefix, postfix, and closed operators resolve"
        prefix_postfix_and_closed_operators_resolve;
      case "general mixfix operators resolve" general_mixfix_operators_resolve;
      case "a part shared with an inner operator ends the hole"
        a_part_shared_with_an_inner_operator_ends_the_hole;
      case "one level needs one associativity"
        one_level_needs_one_associativity;
      case "unparsable sequences report how far they got"
        unparsable_sequences_report_how_far_they_got;
      case "bound names are never operator parts"
        bound_names_are_never_operator_parts;
      case "backtracking is bounded" backtracking_is_bounded;
    ]
