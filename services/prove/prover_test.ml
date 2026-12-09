open Test_support

let prove text = Prover.run (Source.of_string text)

let solution text =
  match prove text with
  | Ok { solutions = [ solution ]; _ } -> solution.replacement
  | Ok _ -> fail "expected one solution"
  | Error error -> fail error.message

let synthesized_identity_is_rechecked_as_source () =
  let signature = "id : (A : Set) → A → A\nid = " in
  let replacement = solution (signature ^ "?") in
  match Check.run (Source.of_string (signature ^ replacement)) with
  | Ok checked -> equal_int ~expected:1 (Check.declarations checked)
  | Error diagnostic -> fail diagnostic.message

let open_goal_names_remain_printable () =
  equal_string ~expected:"Set"
    (solution "choose : (A : Set₁) → Set₁\nchoose Set = ?");
  equal_string ~expected:"x" (solution "id : {A : Set} → A → A\nid x = ?");
  let source = "id : (A : Set) → (x2 : A) → A → A\nid A x2 = ?" in
  let replacement = solution source in
  require
    (String.starts_with ~prefix:"λ " replacement)
    "expected a fresh lambda";
  require
    (not (String.starts_with ~prefix:"λ x2 →" replacement))
    "a generated binder captured a name"

let unprovable_and_malicious_candidates_never_publish () =
  require
    (Result.is_error (prove "bad : (A : Set) → A\nbad = ?"))
    "an arbitrary inhabitant was invented";
  let solve _ _ _ = Some (Typing.Sort 0) in
  match Check.run ~solve (Source.of_string "bad : Set\nbad = ?") with
  | Error diagnostic ->
      equal_string ~expected:"type mismatch" diagnostic.message
  | Ok _ -> fail "a callback bypassed type checking"

let search_limits_are_distinct_from_no_candidate () =
  match
    Prover.run ~max_search:0 (Source.of_string "id : (A : Set) → A → A\nid = ?")
  with
  | Error diagnostic ->
      require
        (diagnostic.kind = Check.Resource)
        "search exhaustion became a type error"
  | Ok _ -> fail "exhausted proof search succeeded"

let proof_search_reuses_cached_surface_views () =
  let tokens = Lexer.scan (Source.of_string "id : (A : Set) → A → A\nid = ?") in
  let syntax = Result.get_ok (Check.parse tokens) in
  let result = Result.get_ok (Prover.from_surface syntax) in
  same syntax (Check.syntax result.checked);
  equal_int ~expected:1 (List.length result.solutions)

let goals_inside_constructor_clauses_recheck_as_source () =
  let source =
    Source.of_string
      "data Nat : Set where\n\
      \  zero : Nat\n\
      \  suc : Nat → Nat\n\
       keep : Nat → Nat → Nat\n\
       keep zero m = ?\n\
       keep (suc n) m = (?)\n"
  in
  let result = Result.get_ok (Prover.run source) in
  equal_int ~expected:2 (List.length result.solutions);
  let tokens = Surface.tokens (Check.syntax result.checked) in
  let completed =
    List.fold_left
      (fun source (solution : Prover.solution) ->
        let token = Lexer.token tokens solution.token in
        Result.get_ok
          (Source.replace source ~start:token.#start ~removed:token.#length
             ~inserted:solution.replacement))
      source
      (List.rev result.solutions)
  in
  require
    (Result.is_ok (Check.run completed))
    "constructor-clause proof edits failed source rechecking"

let () =
  run "prover"
    [
      case "synthesized identity checks again as source"
        synthesized_identity_is_rechecked_as_source;
      case "open goals retain printable uncaptured names"
        open_goal_names_remain_printable;
      case "unprovable and malicious candidates never publish"
        unprovable_and_malicious_candidates_never_publish;
      case "search limits differ from no candidate found"
        search_limits_are_distinct_from_no_candidate;
      case "proof search reuses cached surface views"
        proof_search_reuses_cached_surface_views;
      case "goals in constructor clauses check again as source"
        goals_inside_constructor_clauses_recheck_as_source;
    ]
