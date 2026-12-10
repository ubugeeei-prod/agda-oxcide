open Test_support

let () =
  describe "prove"
    (let prove text = Prove.run (Source.of_string text) in
     let solution text =
       match prove text with
       | Ok { solutions = [ solution ]; _ } -> solution.replacement
       | Ok _ -> fail "expected one solution"
       | Error error -> fail error.message
     in
     [
       it "should ensure that synthesized identity checks again as source"
         (fun () ->
           let signature = "id : (A : Set) → A → A\nid = " in
           let replacement = solution (signature ^ "?") in
           match Check.run (Source.of_string (signature ^ replacement)) with
           | Ok checked -> equal_int ~expected:1 (Check.declarations checked)
           | Error diagnostic -> fail diagnostic.message);
       it "should ensure that open goals retain printable uncaptured names"
         (fun () ->
           equal_string ~expected:"Set"
             (solution "choose : (A : Set₁) → Set₁\nchoose Set = ?");
           equal_string ~expected:"x"
             (solution "id : {A : Set} → A → A\nid x = ?");
           let source = "id : (A : Set) → (x2 : A) → A → A\nid A x2 = ?" in
           let replacement = solution source in
           require
             (String.starts_with ~prefix:"λ " replacement)
             "expected a fresh lambda";
           require
             (not (String.starts_with ~prefix:"λ x2 →" replacement))
             "a generated binder captured a name");
       it "should ensure that unprovable and malicious candidates never publish"
         (fun () ->
           require
             (Result.is_error (prove "bad : (A : Set) → A\nbad = ?"))
             "an arbitrary inhabitant was invented";
           let solve _ _ =
             Some (Core.Sort (Core.Universe (Core.Def Core.level_zero)))
           in
           match Check.run ~solve (Source.of_string "bad : Set\nbad = ?") with
           | Error diagnostic ->
               equal_string ~expected:"unsolved goal" diagnostic.message
           | Ok _ -> fail "a callback bypassed type checking");
       it "should ensure that search limits differ from no candidate found"
         (fun () ->
           match
             Prove.run ~max_search:0
               (Source.of_string "id : (A : Set) → A → A\nid = ?")
           with
           | Error diagnostic ->
               require
                 (diagnostic.kind = Check.Resource)
                 "search exhaustion became a type error"
           | Ok _ -> fail "exhausted proof search succeeded");
       it "should ensure that proof search reuses cached syntax" (fun () ->
           let tokens =
             Lex.scan (Source.of_string "id : (A : Set) → A → A\nid = ?")
           in
           let syntax = Result.get_ok (Check.parse tokens) in
           let result = Result.get_ok (Prove.from_syntax syntax) in
           same syntax (Check.syntax result.checked);
           equal_int ~expected:1 (List.length result.solutions));
       it
         "should ensure that goals in constructor clauses check again as source"
         (fun () ->
           let source =
             Source.of_string
               "data Nat : Set where\n\
               \  zero : Nat\n\
               \  suc : Nat → Nat\n\
                keep : Nat → Nat → Nat\n\
                keep zero m = ?\n\
                keep (suc n) m = (?)\n"
           in
           let result = Result.get_ok (Prove.run source) in
           equal_int ~expected:2 (List.length result.solutions);
           let tokens = Parse.tokens (Check.syntax result.checked) in
           let completed =
             List.fold_left
               (fun source (solution : Prove.solution) ->
                 let token = Lex.token tokens solution.token in
                 Result.get_ok
                   (Source.replace source ~start:token.#start
                      ~removed:token.#length ~inserted:solution.replacement))
               source
               (List.rev result.solutions)
           in
           require
             (Result.is_ok (Check.run completed))
             "constructor-clause proof edits failed source rechecking");
     ])
