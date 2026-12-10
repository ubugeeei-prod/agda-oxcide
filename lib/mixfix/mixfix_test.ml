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

(* A word [p_q] is two parts joined when some operator has [q] follow [p]. *)
let joined word =
  match String.split_on_char '_' word with
  | [ first; second ] when first <> "" && second <> "" -> (
      let follows (notation : Mixfix.notation) =
        let parts = notation.parts in
        let rec at index =
          index + 1 < Array.length parts
          && ((parts.(index) = first && parts.(index + 1) = second)
             || at (index + 1))
        in
        at 0
      in
      match List.filter follows notations with
      | [] -> None
      | candidates -> Some (first, second, candidates))
  | _ -> None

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
         if List.mem word bound then Mixfix.Atom word
         else if candidates <> [] then Mixfix.Part (word, word, candidates)
         else
           match joined word with
           | Some (first, second, candidates) ->
               Mixfix.Joined (word, first, second, candidates)
           | None -> Mixfix.Atom word)
       words)

let rec show = function
  | Mixfix.Leaf atom -> atom
  | Mixfix.Apply (head, arguments) ->
      "(" ^ String.concat " " (show head :: List.map show arguments) ^ ")"
  | Mixfix.Operator (name, _, arguments) ->
      "[" ^ String.concat " " (name :: List.map show arguments) ^ "]"
  | Mixfix.Section (side, name, _, arguments) ->
      "<"
      ^ String.concat " "
          ((match side with
           | Mixfix.Before -> "before"
           | Mixfix.After -> "after"
           | Mixfix.Within hole -> "within " ^ string_of_int hole)
          :: name :: List.map show arguments)
      ^ ">"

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

let ordinary_applications_preserve_order_and_budget () =
  require (Mixfix.resolve [||] = Error (-1)) "the empty token array parsed";
  let tokens = Array.init 1024 (fun index -> Mixfix.Atom index) in
  raises ~expected:"Mixfix.Resource_exhausted"
    ~matches:(function Mixfix.Resource_exhausted -> true | _ -> false)
    (fun () -> ignore (Mixfix.resolve ~max_steps:0 tokens));
  invalid_argument (fun () -> ignore (Mixfix.resolve ~max_steps:(-1) tokens));
  match Mixfix.resolve ~max_steps:1 tokens with
  | Ok (Mixfix.Apply (Mixfix.Leaf 0, arguments)) ->
      equal_int ~expected:1023 (List.length arguments);
      List.iteri
        (fun index -> function
          | Mixfix.Leaf value -> equal_int ~expected:(index + 1) value
          | _ -> fail "an argument changed shape")
        arguments
  | _ -> fail "the head of an ordinary application changed"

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

(* Operators of one level in every shape: [⊖_] prefix, [_‼] postfix, [_⊕_]
   left, [_⊗_] right, [_≈_] not associative, all at level 6, and [_∘_] right
   at level 9. A word [_p] or [p_] is the part [p] with that hole left open. *)
let one_level =
  List.filter_map
    (fun (name, fixity) -> Mixfix.notation name fixity)
    [
      ("⊖_", fixity Mixfix.Non 6.0);
      ("_‼", fixity Mixfix.Non 6.0);
      ("_⊕_", fixity Mixfix.Left 6.0);
      ("_⊗_", fixity Mixfix.Right 6.0);
      ("_≈_", fixity Mixfix.Non 6.0);
      ("_∘_", fixity Mixfix.Right 9.0);
      ("_*_", fixity Mixfix.Left 7.0);
      ("if_then_else_", fixity Mixfix.Non 0.0);
      ("_⟨_⟩_", fixity Mixfix.Non 5.0);
    ]

let level text =
  let having part =
    List.filter
      (fun (notation : Mixfix.notation) ->
        Array.exists (String.equal part) notation.parts)
      one_level
  in
  let token word =
    let size = String.length word in
    match having word with
    | _ :: _ as candidates -> Mixfix.Part (word, word, candidates)
    | [] ->
        if size > 1 && word.[0] = '_' then
          let part = String.sub word 1 (size - 1) in
          Mixfix.Opening (Mixfix.Before, word, part, having part)
        else if size > 1 && word.[size - 1] = '_' then
          let part = String.sub word 0 (size - 1) in
          Mixfix.Opening (Mixfix.After, word, part, having part)
        else Mixfix.Atom word
  in
  match
    Mixfix.resolve
      (Array.of_list (List.map token (String.split_on_char ' ' text)))
  with
  | Ok tree -> show tree
  | Error _ -> "error"

let prefix_operators_join_the_right_form_of_their_level () =
  equal_string ~expected:"[⊖_ [⊖_ a]]" (level "⊖ ⊖ a");
  (* A prefix operator reaches over right-associative operators of its level… *)
  equal_string ~expected:"[⊖_ [_⊗_ a b]]" (level "⊖ a ⊗ b");
  equal_string ~expected:"[_⊗_ a [⊖_ b]]" (level "a ⊗ ⊖ b");
  (* … and is no operand of a left-associative or non-associative one. *)
  equal_string ~expected:"error" (level "⊖ a ⊕ b");
  equal_string ~expected:"error" (level "a ⊕ ⊖ b");
  equal_string ~expected:"error" (level "⊖ a ≈ b");
  (* Under a tighter operator it needs parentheses; over one it does not. *)
  equal_string ~expected:"error" (level "a * ⊖ b");
  equal_string ~expected:"[⊖_ [_*_ a b]]" (level "⊖ a * b")

let postfix_operators_join_the_left_form_of_their_level () =
  equal_string ~expected:"[_‼ [_‼ a]]" (level "a ‼ ‼");
  equal_string ~expected:"[_⊕_ [_‼ a] b]" (level "a ‼ ⊕ b");
  equal_string ~expected:"[_‼ [_⊕_ a b]]" (level "a ⊕ b ‼");
  equal_string ~expected:"error" (level "a ‼ ⊗ b");
  equal_string ~expected:"error" (level "a ⊗ b ‼");
  equal_string ~expected:"error" (level "a ‼ * b");
  equal_string ~expected:"[_‼ [_*_ a b]]" (level "a * b ‼");
  (* The right form and the left form of one level do not combine. *)
  equal_string ~expected:"error" (level "⊖ a ‼")

let a_section_is_the_prefix_or_postfix_operator_that_remains () =
  equal_string ~expected:"<before _⊕_ a>" (level "_⊕ a");
  equal_string ~expected:"<after _⊕_ a>" (level "a ⊕_");
  (* The open side follows the rule of a prefix or postfix operator, the
     other side the rule of the operator itself. *)
  equal_string ~expected:"<before _∘_ [_∘_ f g]>" (level "_∘ f ∘ g");
  equal_string ~expected:"error" (level "_⊕ a ⊕ b");
  equal_string ~expected:"<after _⊕_ [_⊕_ a b]>" (level "a ⊕ b ⊕_");
  equal_string ~expected:"error" (level "f ∘ g ∘_");
  equal_string ~expected:"error" (level "f ∘_ ∘ g");
  equal_string ~expected:"<before _⊕_ [_*_ a b]>" (level "_⊕ a * b");
  equal_string ~expected:"<after _⊕_ [_*_ a b]>" (level "a * b ⊕_");
  equal_string ~expected:"error" (level "a ⊕_ * b");
  (* A section of an operator with several parts keeps its inner holes. *)
  equal_string ~expected:"<before _⟨_⟩_ f b>" (level "_⟨ f ⟩ b");
  equal_string ~expected:"<after _⟨_⟩_ a f>" (level "a ⟨ f ⟩_");
  equal_string ~expected:"<after if_then_else_ c a>" (level "if c then a else_");
  (* A hole can only be left open where the operator has one. *)
  equal_string ~expected:"error" (level "_⊖ a");
  equal_string ~expected:"error" (level "a ‼_");
  equal_string ~expected:"error" (level "⊕_")

let two_parts_joined_leave_the_hole_between_them_open () =
  equal_string ~expected:"<within 1 ⟨_,_⟩ a>" (resolve "⟨ a ,_⟩");
  equal_string ~expected:"<within 0 ⟨_,_⟩ b>" (resolve "⟨_, b ⟩");
  (* The other holes are read as if the open one had been filled. *)
  equal_string ~expected:"<within 1 ⟨_,_⟩ [_+_ a b]>" (resolve "⟨ a + b ,_⟩");
  equal_string ~expected:"<within 1 _[_]≔_ m v>" (resolve "m [_]≔ v");
  equal_string ~expected:"<within 0 if_then_else_ a b>"
    (resolve "if_then a else b");
  equal_string ~expected:"<within 0 if_then_ a>" (resolve "if_then a");
  (* A closed operator is an operand wherever it stands. *)
  equal_string ~expected:"(f <within 1 ⟨_,_⟩ a> c)" (resolve "f ⟨ a ,_⟩ c");
  equal_string ~expected:"[_+_ <within 1 ⟨_,_⟩ a> c]" (resolve "⟨ a ,_⟩ + c");
  equal_string ~expected:"<within 1 ⟨_,_⟩ <within 0 ⟨_,_⟩ b>>"
    (resolve "⟨ ⟨_, b ⟩ ,_⟩");
  (* A position that cannot be parsed is reported in the tokens as given. *)
  equal_string ~expected:"error at 3" (resolve "⟨ a ,_⟩ ⟩");
  equal_string ~expected:"error at 1" (resolve "a ,_⟩");
  (* Parts that do not follow each other in any operator are no token. *)
  equal_string ~expected:"(a ⟩_, b)" (resolve "a ⟩_, b")

let unparsable_sequences_report_how_far_they_got () =
  equal_string ~expected:"error at 1" (resolve "a +");
  equal_string ~expected:"error at 0" (resolve "+ a");
  equal_string ~expected:"error at 2" (resolve "a + +");
  equal_string ~expected:"error at 3" (resolve "⟨ a , b");
  match Mixfix.resolve [||] with
  | Error 0 | Error -1 -> ()
  | _ -> fail "an empty sequence parsed"

(* An operator continues only with its own parts, in order, each spelled as
   the operator spells it and naming the operator among its candidates. *)
let operators_continue_only_with_their_own_parts () =
  equal_string ~expected:"error at 0" (resolve "then c then a else b");
  equal_string ~expected:"error" (level "if c then a then");
  equal_string ~expected:"error" (level "if c then a then_");
  (* Only an operator of one part is a section [e ∙_] of its first part. *)
  equal_string ~expected:"error" (level "a ⟨_");
  equal_string ~expected:"error" (level "_⟩ f ⟩ b");
  let if_then =
    List.filter
      (fun (notation : Mixfix.notation) -> notation.name = "if_then_")
      notations
  in
  let stranger =
    [|
      Mixfix.Part ("if", "if", if_then);
      Mixfix.Atom "c";
      Mixfix.Part ("then", "then", []);
      Mixfix.Atom "a";
    |]
  in
  require
    (Result.is_error (Mixfix.resolve stranger))
    "a part that does not name the operator continued it"

(* An infix operator of another level is no part of a right form. *)
let right_forms_take_operators_of_their_own_level () =
  equal_string ~expected:"[_∷_ [-_ a] b]" (resolve "- a ∷ b");
  equal_string ~expected:"error" (level "a * _⊕ b");
  equal_string ~expected:"<before _‼>" (level "_‼");
  (* A section with no hole after its part is closed: it is applied. *)
  equal_string ~expected:"(<before _‼> a)" (level "_‼ a")

(* One step for the atom, then one for each attempt at an operator and each
   operand: [a + b] costs three. *)
let every_attempt_costs_a_step () =
  let exhausted max_steps words =
    match Mixfix.resolve ~max_steps (tokens words) with
    | _ -> false
    | exception Mixfix.Resource_exhausted -> true
  in
  require (not (exhausted 1 [ "a" ])) "one atom needs one step";
  require (exhausted 0 [ "a" ]) "no step resolved an atom";
  require (not (exhausted 3 [ "a"; "+"; "b" ])) "an infix needs three steps";
  require (exhausted 2 [ "a"; "+"; "b" ]) "an attempt cost no step"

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
  describe "mixfix"
    [
      it "should ensure that names split into parts and holes"
        names_split_into_parts_and_holes;
      it "should ensure that precedence and associativity group operands"
        precedence_and_associativity_group_operands;
      it "should ensure that application binds tighter than operators"
        application_binds_tighter_than_operators;
      it "should keep ordinary applications in source order within their budget"
        ordinary_applications_preserve_order_and_budget;
      it "should ensure that prefix, postfix, and closed operators resolve"
        prefix_postfix_and_closed_operators_resolve;
      it "should ensure that general mixfix operators resolve"
        general_mixfix_operators_resolve;
      it "should ensure that a part shared with an inner operator ends the hole"
        a_part_shared_with_an_inner_operator_ends_the_hole;
      it "should ensure that one level needs one associativity"
        one_level_needs_one_associativity;
      it
        "should ensure that prefix operators join the right form of their level"
        prefix_operators_join_the_right_form_of_their_level;
      it
        "should ensure that postfix operators join the left form of their level"
        postfix_operators_join_the_left_form_of_their_level;
      it
        "should ensure that a section is the prefix or postfix operator that \
         remains"
        a_section_is_the_prefix_or_postfix_operator_that_remains;
      it "should ensure that two parts joined leave the hole between them open"
        two_parts_joined_leave_the_hole_between_them_open;
      it "should ensure that unparsable sequences report how far they got"
        unparsable_sequences_report_how_far_they_got;
      it "should ensure that operators continue only with their own parts"
        operators_continue_only_with_their_own_parts;
      it "should ensure that right forms take operators of their own level"
        right_forms_take_operators_of_their_own_level;
      it "should ensure that every attempt costs a step"
        every_attempt_costs_a_step;
      it "should bound names are never operator parts"
        bound_names_are_never_operator_parts;
      it "should ensure that backtracking is bounded" backtracking_is_bounded;
    ]
