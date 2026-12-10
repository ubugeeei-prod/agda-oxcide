open Test_support

let cursor text = Cursor.cursor_of (Lex.scan (Source.of_string text))
let expression text = Grammar.expression (cursor text)

let rejects text fragment =
  match expression text with
  | _ -> failf "accepted %S" text
  | exception Concrete.Error { message; _ } ->
      require
        (String.length fragment <= String.length message
        && String.sub message 0 (String.length fragment) = fragment)
        (Printf.sprintf "expected %S, got %S" fragment message)

let arrows_associate_to_the_right () =
  match (expression "A → B → C").form with
  | Concrete.Arrow
      (_, { form = Concrete.Arrow (_, { form = Concrete.Ident; _ }); _ }) ->
      ()
  | _ -> fail "A → B → C is not A → (B → C)"

let a_parenthesized_arrow_is_one_domain () =
  match (expression "(A → B) → C").form with
  | Concrete.Arrow
      ({ form = Concrete.Paren { form = Concrete.Arrow _; _ }; _ }, _) ->
      ()
  | _ -> fail "the parenthesized domain was flattened"

let telescopes_bind_before_their_codomain () =
  match (expression "(x y : A) {z : B} .(w : C) → D").form with
  | Concrete.Pi ([ first; second; third ], _) ->
      equal_int ~expected:2 (List.length first.names);
      require (first.visibility = Concrete.Explicit) "first visibility";
      require (second.visibility = Concrete.Implicit) "second visibility";
      require (third.irrelevant && not first.irrelevant) "irrelevance";
      require (third.type_ <> None) "a typed binder lost its type"
  | _ -> fail "the telescope was not parsed"

let a_binder_may_be_a_pattern_with_or_without_a_name () =
  (match (expression "((a , b) : A) → B").form with
  | Concrete.Pi ([ { names = []; pattern = Some _; _ } ], _) -> ()
  | _ -> fail "a pattern in place of the names");
  (match (expression "(p@(a , b) : A) → B").form with
  | Concrete.Pi
      ( [ { names = [ _ ]; pattern = Some { form = Concrete.Paren _; _ }; _ } ],
        _ ) ->
      ()
  | _ -> fail "a name and a pattern");
  (* An as-pattern that is no binder is an application argument. *)
  match (expression "f p@(a , b)").form with
  | Concrete.Raw_app [ _; { form = Concrete.As _; _ } ] -> ()
  | _ -> fail "an as-pattern among arguments"

let quantifiers_allow_untyped_binders () =
  match (expression "∀ {n} m (k : A) → B").form with
  | Concrete.Pi ([ hidden; plain; typed ], _) ->
      require
        (hidden.visibility = Concrete.Implicit && hidden.type_ = None)
        "hidden";
      require
        (plain.visibility = Concrete.Explicit && plain.type_ = None)
        "plain";
      require (typed.type_ <> None) "typed"
  | _ -> fail "the quantifier was not parsed"

let applications_stay_raw () =
  (match (expression "f x + g y").form with
  | Concrete.Raw_app atoms -> equal_int ~expected:5 (List.length atoms)
  | _ -> fail "an application was resolved by the grammar");
  match (expression "f λ x → x y").form with
  | Concrete.Raw_app
      [
        _;
        { form = Concrete.Lambda ([ _ ], { form = Concrete.Raw_app _; _ }); _ };
      ] ->
      ()
  | _ -> fail "a trailing lambda did not extend to the end"

let lambdas_distinguish_binders_clauses_and_absurdity () =
  (match (expression "λ {x} y → x").form with
  | Concrete.Lambda ([ hidden; plain ], _) ->
      require (hidden.visibility = Concrete.Implicit) "hidden binder";
      require (plain.visibility = Concrete.Explicit) "plain binder"
  | _ -> fail "binders");
  (match (expression "λ { (c x) → x ; d → e }").form with
  | Concrete.Ext_lambda [ first; second ] ->
      require (first.body <> None && second.body <> None) "clause bodies"
  | _ -> fail "clauses");
  (match (expression "λ { () }").form with
  | Concrete.Ext_lambda [ { body = None; _ } ] -> ()
  | _ -> fail "an absurd clause");
  match (expression "λ ()").form with
  | Concrete.Absurd_lambda Concrete.Explicit -> ()
  | _ -> fail "an absurd lambda"

let atoms_keep_their_pattern_forms () =
  let atom text = (Grammar.atom (cursor text)).form in
  (match atom ".x" with Concrete.Dot _ -> () | _ -> fail "dot");
  (match atom "()" with Concrete.Absurd -> () | _ -> fail "absurd");
  (match atom "x@(c y)" with Concrete.As (_, _) -> () | _ -> fail "as");
  (match atom "{x = y}" with
  | Concrete.Braces { form = Concrete.Named (_, _); _ } -> ()
  | _ -> fail "named");
  (match atom "{{x}}" with
  | Concrete.Double_braces _ -> ()
  | _ -> fail "instance");
  (match atom "..." with Concrete.Ellipsis -> () | _ -> fail "ellipsis");
  (match atom "A.B.c" with Concrete.Ident -> () | _ -> fail "qualified");
  match atom "record { a = x ; b = y }" with
  | Concrete.Record_expr [ _; _ ] -> ()
  | _ -> fail "record"

let idiom_brackets_stand_alone () =
  let atom text = (Grammar.atom (cursor text)).form in
  (match atom "⦇ f a b ⦈" with
  | Concrete.Idiom { form = Concrete.Raw_app [ _; _; _ ]; _ } -> ()
  | _ -> fail "an idiom bracket around an application");
  (match atom "⦇ f ⦈" with
  | Concrete.Idiom { form = Concrete.Ident; _ } -> ()
  | _ -> fail "an idiom bracket around a name");
  (* Joined to other characters the brackets are part of a name. *)
  (match atom "⦇f" with Concrete.Ident -> () | _ -> fail "a name with ⦇");
  (match (expression "f ⦇ g a ⦈ b").form with
  | Concrete.Raw_app [ _; { form = Concrete.Idiom _; _ }; _ ] -> ()
  | _ -> fail "an idiom bracket as an argument");
  rejects "⦇ f a" "expected ⦈ to close the idiom bracket";
  rejects "⦇ ⦈" "expected an expression"

let do_keeps_the_statements_and_source_intervals () =
  let cursor = cursor "do\n  x ← f y\n  _ <- g x\n  h x\n  x" in
  let expression = Grammar.expression cursor in
  let text = Concrete.name_text cursor.tokens in
  equal_string ~expected:"do\n  x ← f y\n  _ <- g x\n  h x\n  x"
    (text expression);
  match expression.form with
  | Concrete.Do ([ Do_bind first; Do_bind second; Do_then action ], result) ->
      equal_string ~expected:"x" (Lex.text cursor.tokens first.name);
      equal_string ~expected:"←" (Lex.text cursor.tokens first.arrow);
      equal_string ~expected:"f y" (text first.value);
      equal_string ~expected:"_" (Lex.text cursor.tokens second.name);
      equal_string ~expected:"<-" (Lex.text cursor.tokens second.arrow);
      equal_string ~expected:"g x" (text second.value);
      equal_string ~expected:"h x" (text action);
      equal_string ~expected:"x" (text result)
  | _ -> fail "the do statements were not parsed in source order"

let do_reports_unsupported_forms_and_resource_limits () =
  rejects "do" "a do block needs a statement";
  rejects "do x ←" "a do bind needs an expression";
  rejects "do x ← m" "a do block must end with an expression";
  rejects "do\n  (f x) ← m\n  x" "unsupported syntax: pattern in a do bind";
  rejects "do\n  x ← m\n    where b → n\n  x"
    "unsupported syntax: where clauses";
  rejects "do\n  let x = m\n  x" "unsupported syntax: let statement";
  rejects "do { x ; y }" "unsupported syntax: explicit braces";
  let parse max_depth block =
    Grammar.expression
      (Cursor.cursor_of ~max_depth (Lex.scan (Source.of_string block)))
  in
  let bounded block max_depth =
    ignore (parse max_depth block);
    match parse (max_depth - 1) block with
    | _ -> fail "a do block exceeded its depth limit"
    | exception Concrete.Resource_exhausted -> ()
  in
  bounded "do\n  x\n  x\n  x" 5;
  bounded "do\n  x\n  do\n    x\n    x" 6

let malformed_expressions_are_errors () =
  rejects "" "expected an expression";
  rejects "(x" "expected right_paren";
  rejects "λ → x" "a lambda needs a binder";
  rejects "∀ → x" "a quantifier needs a binder";
  rejects "(x : A) y" "expected arrow";
  rejects "1.5" "unsupported syntax";
  rejects "λ (x , y)" "expected arrow";
  rejects "∀ (x , y) → x" "unsupported syntax: pattern-matching binder"

let erasure_in_domain_free_binders () =
  match (expression "λ (@erased x) {@0 y z} {{@0 instanceArg}} → x").form with
  | Concrete.Lambda
      ( [
          { visibility = Explicit; erasure = Some _; irrelevant = false; _ };
          { visibility = Implicit; erasure = Some both; _ };
          { visibility = Implicit; erasure = Some other; _ };
          { visibility = Instance; erasure = Some _; _ };
        ],
        _ ) ->
      same both other
  | _ -> fail "erased domain-free binders were lost or reclassified"

let unexpected_at_annotations_are_errors () =
  rejects "@1 A → A" "unsupported syntax: expected @0 or @erased";
  rejects "(@linear x : A) → A" "unsupported syntax: expected @0 or @erased";
  rejects "@0 A" "expected arrow";
  rejects "λ {@0} → A" "expected a hidden binder name";
  rejects "λ (@erased) → A" "expected a hidden binder name"

let instance_delimiters_preserve_visibility_and_spelling () =
  let parse text expected =
    let cursor = cursor text in
    let node = Grammar.atom cursor in
    equal_string ~expected:text (Concrete.name_text cursor.tokens node);
    match node.form with
    | Concrete.Double_braces { form = Ident; _ } -> ()
    | _ -> fail expected
  in
  parse "⦃ x ⦄" "a Unicode pair is an instance argument";
  parse "{{ x ⦄" "a Unicode close completes an ASCII instance argument";
  parse "⦃ x }}" "an ASCII close completes a Unicode instance argument";
  (match (expression "∀ ⦃ x : A ⦄ ⦃ @0 y ⦄ → A").form with
  | Concrete.Pi
      ( [
          { visibility = Instance; type_ = Some _; erasure = None; _ };
          { visibility = Instance; type_ = None; erasure = Some _; _ };
        ],
        _ ) ->
      ()
  | _ -> fail "the Unicode binders did not survive the telescope");
  rejects "⦃ x } }" "expected adjacent closing instance braces";
  rejects "{ x ⦄" "expected right_brace"

let () =
  describe "grammar"
    [
      it "should ensure that arrows associate to the right"
        arrows_associate_to_the_right;
      it "should ensure that a parenthesized arrow is one domain"
        a_parenthesized_arrow_is_one_domain;
      it "should ensure that telescopes bind before their codomain"
        telescopes_bind_before_their_codomain;
      it "should ensure that a binder may be a pattern, with or without a name"
        a_binder_may_be_a_pattern_with_or_without_a_name;
      it "should ensure that quantifiers allow untyped binders"
        quantifiers_allow_untyped_binders;
      it "should ensure that applications stay raw" applications_stay_raw;
      it
        "should ensure that lambdas distinguish binders, clauses, and absurdity"
        lambdas_distinguish_binders_clauses_and_absurdity;
      it "should ensure that atoms keep their pattern forms"
        atoms_keep_their_pattern_forms;
      it "should ensure that idiom brackets stand alone"
        idiom_brackets_stand_alone;
      it "should preserve do statements and their source intervals"
        do_keeps_the_statements_and_source_intervals;
      it "should reject unsupported and excessively long do blocks"
        do_reports_unsupported_forms_and_resource_limits;
      it "should ensure that malformed expressions are errors"
        malformed_expressions_are_errors;
      it "should retain erasure on visible, hidden, and instance binders"
        erasure_in_domain_free_binders;
      it "should reject unknown quantities and incomplete annotations"
        unexpected_at_annotations_are_errors;
      it "should preserve instance visibility and the original delimiters"
        instance_delimiters_preserve_visibility_and_spelling;
    ]
