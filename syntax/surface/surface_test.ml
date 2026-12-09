open Test_support

let parse text = Surface.parse (Lexer.scan (Source.of_string text))

let definition = function
  | Surface.Definition declaration -> declaration
  | Surface.Datatype _ -> fail "expected a function definition"

let rejected text =
  raises ~expected:"surface diagnostic"
    ~matches:(function Surface.Error _ -> true | _ -> false)
    (fun () -> ignore (parse text))

let identity_views_keep_the_original_syntax () =
  let text =
    "{-# OPTIONS --safe --without-K #-}\n\
     module identity where\n\n\
     identity : {A : Set} → A → A\n\
     identity value = value\n"
  in
  let file = parse text in
  let tree = Surface.tree file in
  equal_string ~expected:text (Tree.to_string tree);
  same tree (Surface.tree file);
  equal_int ~expected:1 (List.length (Surface.declarations file));
  match Surface.declarations file with
  | [ Surface.Definition declaration ] -> (
      equal_string ~expected:"identity"
        (Lexer.text (Surface.tokens file) declaration.name);
      equal_int ~expected:1 (List.length declaration.parameters);
      match declaration.signature.form with
      | Surface.Function (binder, _, _) ->
          require
            (binder.visibility = Surface.Implicit)
            "implicit binder was lost"
      | _ -> fail "expected an implicit dependent function")
  | _ -> fail "expected one declaration"

let dependent_and_lambda_forms_preserve_roles () =
  let file = parse "id : (A : Set) → A → A\nid A x = (λ y → y) x\n" in
  let declaration = definition (List.hd (Surface.declarations file)) in
  equal_int ~expected:2 (List.length declaration.parameters);
  (match declaration.body.form with
  | Surface.Application (Surface.Explicit, _, _) -> ()
  | _ -> fail "application role was lost");
  require
    (declaration.body.tokens == Surface.tokens file)
    "view lost its source owner"

let declaration_layout_and_signatures_are_required () =
  List.iter rejected
    [
      "x : Set\ny = x";
      "x = Set";
      "x : Set\nx =";
      "x : (Set\nx = Set";
      "x : Set ->\nSet\nx = Set";
      "module";
      "module where";
      "module M.";
      "module M where\nx : Set\n x = Set";
    ]

let unsupported_features_do_not_become_empty_successes () =
  List.iter rejected
    [
      "open import X";
      "postulate A : Set";
      "record A : Set where";
      "data A (B : Set) : Set where";
      "{-# OPTIONS --type-in-type #-}\nmodule M where";
      "{-# TERMINATING #-}\nf : Set\nf = f";
      "\xff";
    ]

let goals_are_visible_to_tools () =
  let file = parse "goal : Set\ngoal = {! later !}\n" in
  match (definition (List.hd (Surface.declarations file))).body.form with
  | Surface.Goal -> ()
  | _ -> fail "a goal became an ordinary name"

let universes_and_resource_limits_are_checked () =
  let file = parse "U : Set₁\nU = Set\n" in
  (match (definition (List.hd (Surface.declarations file))).signature.form with
  | Surface.Name token ->
      equal_string ~expected:"Set₁" (Lexer.text (Surface.tokens file) token)
  | _ -> fail "subscript universe was lost");
  raises ~expected:"surface resource exhaustion"
    ~matches:(function Surface.Resource_exhausted -> true | _ -> false)
    (fun () ->
      ignore
        (Surface.parse ~max_nodes:0
           (Lexer.scan (Source.of_string "x : Set\nx = Set"))));
  invalid_argument (fun () ->
      ignore (Surface.parse ~max_depth:(-1) (Lexer.scan (Source.of_string ""))))

let datatype_views_preserve_constructor_order_and_source () =
  let text =
    "data Nat : Set where\n\
    \  -- Constructors keep their trivia.\n\
    \  zero : Nat\n\
    \  suc : Nat → Nat\n\
     one : Nat\n\
     one = suc zero\n"
  in
  let file = parse text in
  equal_string ~expected:text (Tree.to_string (Surface.tree file));
  match Surface.declarations file with
  | [ Surface.Datatype declaration; Surface.Definition _ ] ->
      equal_string ~expected:"Nat"
        (Lexer.text (Surface.tokens file) declaration.name);
      let names =
        List.map
          (fun (constructor : Surface.constructor) ->
            same (Surface.tokens file) constructor.signature.tokens;
            Lexer.text (Surface.tokens file) constructor.name)
          declaration.constructors
      in
      require
        (names = [ "zero"; "suc" ])
        "constructor order or source ownership changed"
  | _ -> fail "datatype and function declaration order changed"

let empty_datatypes_stop_at_the_next_declaration () =
  match
    Surface.declarations (parse "data Empty : Set where\nU : Set₁\nU = Set\n")
  with
  | [ Surface.Datatype { constructors = []; _ }; Surface.Definition _ ] -> ()
  | _ -> fail "empty datatype swallowed the next declaration"

let malformed_constructor_layout_is_rejected () =
  List.iter rejected
    [
      "data D : Set";
      "data : Set where";
      "data D : Set where\n  c D";
      "data D : Set where\n  c : D\n   other : D";
      "data D : Set where { c : D }";
    ]

let clauses_and_constructor_fields_keep_their_token_origins () =
  let text =
    "add : Nat → Nat → Nat\nadd zero m = m\nadd (suc n) m = suc (add n m)\n"
  in
  let file = parse text in
  equal_string ~expected:text (Tree.to_string (Surface.tree file));
  let declaration = definition (List.hd (Surface.declarations file)) in
  match declaration.additional_clauses with
  | [ clause ] -> (
      match clause.parameters with
      | Surface.Apply_pattern
          {
            name;
            arguments = [ Surface.Name_pattern { name = field; _ } ];
            first;
            last;
            _;
          }
        :: _ ->
          let tokens = Surface.tokens file in
          equal_string ~expected:"suc" (Lexer.text tokens name);
          equal_string ~expected:"n" (Lexer.text tokens field);
          require
            ((Lexer.token tokens first).#kind = Lexer.Left_paren)
            "pattern lost its opening delimiter";
          require
            ((Lexer.token tokens (last - 1)).#kind = Lexer.Right_paren)
            "pattern lost its closing delimiter"
      | _ -> fail "constructor field views were not retained")
  | _ -> fail "consecutive clauses became separate declarations"

let () =
  run "surface"
    [
      case "identity views retain original syntax"
        identity_views_keep_the_original_syntax;
      case "dependent types and lambdas retain roles"
        dependent_and_lambda_forms_preserve_roles;
      case "layout and matching signatures are required"
        declaration_layout_and_signatures_are_required;
      case "unsupported features never become empty successes"
        unsupported_features_do_not_become_empty_successes;
      case "goals remain visible to tools" goals_are_visible_to_tools;
      case "universes and resource limits are checked"
        universes_and_resource_limits_are_checked;
      case "datatype views retain constructor order and original source"
        datatype_views_preserve_constructor_order_and_source;
      case "empty datatypes stop at the next declaration"
        empty_datatypes_stop_at_the_next_declaration;
      case "malformed constructor layout is rejected"
        malformed_constructor_layout_is_rejected;
      case "clauses retain constructor field and delimiter origins"
        clauses_and_constructor_fields_keep_their_token_origins;
    ]
