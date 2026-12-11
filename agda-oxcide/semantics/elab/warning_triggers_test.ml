let describe, assert_eq = Test.(describe, assert_eq)

let () =
  describe "warning triggers" @@ fun it ->
  let refusal pragma source =
    let options =
      match Options.apply Options.default (String.split_on_char ' ' pragma) with
      | Ok (options, _) -> options
      | Error message -> failwith message
    in
    let tokens = Lex.scan (Source.of_string source) in
    Option.map
      (fun (warning, token) -> (Warnings.name warning, Lex.text tokens token))
      (Warning_triggers.refusal options tokens)
  in

  it "should refuse nothing unless warnings are errors" (fun () ->
      assert_eq ~expected:None (refusal "--exact-split" "private\n  x : Set");
      assert_eq ~expected:None
        (refusal "-Werror -Wnoerror" "{-# DISPLAY f x = x #-}"));

  it "should name an undecided warning that the source could raise" (fun () ->
      assert_eq
        ~expected:(Some ("RewritesNothing", "rewrite"))
        (refusal "-W ignore -Werror -WRewritesNothing"
           "module M where\nf : Set\nf rewrite p = Set\n");
      assert_eq
        ~expected:(Some ("NotInScope", "{-# DISPLAY f x = x #-}"))
        (refusal "-W ignore -WNotInScope -Werror"
           "module M where\n{-# DISPLAY f x = x #-}");
      (* A warning that could arise anywhere is named at the first token. *)
      assert_eq
        ~expected:(Some ("PatternShadowsConstructor", "module"))
        (refusal "-Werror" "module M where\n"));

  it "should find each syntactic mark that can raise a warning" (fun () ->
      let only warning = "-W ignore -W" ^ warning ^ " -Werror" in
      let named warning source expected =
        assert_eq
          ~expected:(Some (warning, expected))
          (refusal (only warning) source)
      in
      named "EmptyConstructor" "module M where\ndata _ where\n" "data";
      named "MisplacedAttributes" "module M where\nx : @0 Set\n" "@";
      named "FixingRelevance" "module M where\nf : .Set → Set\n" ".";
      named "InstanceArgWithExplicitArg" "module M where\nf : ⦃ Set ⦄ → Set\n"
        "⦃";
      named "InstanceArgWithExplicitArg" "module M where\nf : {{Set}} → Set\n"
        "{";
      (* Trivia between the parentheses still makes an absurd pattern. *)
      named "AbsurdPatternRequiresAbsentRHS" "module M where\nf ( ) = x\n" "(";
      named "UnreachableClauses" "module M where\nf 3 = 4\n" "3";
      named "InlineNoExactSplit" "module M where\n{-# INLINE f #-}\n"
        "{-# INLINE f #-}";
      (* A single brace or parenthesis is no mark. *)
      assert_eq ~expected:None
        (refusal
           (only "InstanceArgWithExplicitArg")
           "module M where\nf : {A : Set} → Set\n");
      assert_eq ~expected:None
        (refusal (only "AbsurdPatternRequiresAbsentRHS") "module M where\n(");
      (* A pragma without words names nothing. *)
      assert_eq ~expected:None
        (refusal (only "InlineNoExactSplit") "module M where\n{-# #-}\n"));

  it "should name the first token for warnings that could arise anywhere"
    (fun () ->
      List.iter
        (fun warning ->
          assert_eq
            ~expected:(Some (warning, "module"))
            (refusal ("-W ignore -W" ^ warning ^ " -Werror") "module M where\n"))
        [ "ShadowingInTelescope"; "CoverageNoExactSplit"; "UselessPragma" ];
      (* An indexed match is unsupported only under --cubical-compatible. *)
      assert_eq ~expected:None
        (refusal "-W ignore -WUnsupportedIndexedMatch -Werror"
           "module M where\n");
      assert_eq
        ~expected:(Some ("UnsupportedIndexedMatch", "module"))
        (refusal
           "--cubical-compatible -W ignore -WUnsupportedIndexedMatch -Werror"
           "module M where\n"));

  it "should accept a source without the syntax of a fatal warning" (fun () ->
      assert_eq ~expected:None
        (refusal
           "-Werror -WnoPatternShadowsConstructor -WnoEmptyWhere \
            -WnoUselessPragma"
           "module M where\nx : Set₁\nx = Set\n");
      assert_eq ~expected:None
        (refusal "-Werror -W ignore" "module M where\nprivate\n"));

  it "should follow the options that make a warning possible" (fun () ->
      assert_eq ~expected:true
        (Warning_triggers.decided UnsupportedIndexedMatch);
      assert_eq ~expected:true (Warning_triggers.decided UselessPrivate);
      assert_eq ~expected:false (Warning_triggers.decided RewritesNothing);
      assert_eq ~expected:true (Warning_triggers.decided TerminationIssue))
