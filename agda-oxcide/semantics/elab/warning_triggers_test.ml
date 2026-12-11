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
        ~expected:(Some ("UnsupportedIndexedMatch", "module"))
        (refusal "-Werror --cubical-compatible" "module M where\n");
      assert_eq ~expected:None (refusal "-Werror" "module M where\n"));

  it "should find each syntactic mark that can raise a warning" (fun () ->
      let only warning = "-W ignore -W" ^ warning ^ " -Werror" in
      let named warning source expected =
        assert_eq
          ~expected:(Some (warning, expected))
          (refusal (only warning) source)
      in
      named "EmptyConstructor" "module M where\ndata _ where\n" "data";
      named "MisplacedAttributes" "module M where\nx : @0 Set\n" "@";
      named "WithClauseProjectionFixityMismatch"
        "module M where\nf : .Set → Set\n" ".";
      named "InstanceArgWithExplicitArg" "module M where\nf : ⦃ Set ⦄ → Set\n"
        "⦃";
      named "InstanceArgWithExplicitArg" "module M where\nf : {{Set}} → Set\n"
        "{";
      (* Trivia between the parentheses still makes an absurd pattern. *)
      named "AbsurdPatternRequiresAbsentRHS" "module M where\nf ( ) = x\n" "(";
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
        [ "ShadowingInTelescope"; "UnknownFixityInMixfixDecl" ];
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

let () =
  describe "warning trigger marks" @@ fun it ->
  let refusal flag source =
    let options =
      match
        Options.apply Options.default [ "-W"; "ignore"; "-W"; flag; "-Werror" ]
      with
      | Ok (options, _) -> options
      | Error message -> failwith message
    in
    let tokens = Lex.scan (Source.of_string source) in
    Option.map
      (fun (warning, token) -> (Warnings.name warning, Lex.text tokens token))
      (Warning_triggers.refusal options tokens)
  in

  it "should classify every warning" (fun () ->
      let undecided =
        Warnings.fold
          (fun warning count ->
            if Warning_triggers.decided warning then count else count + 1)
          0
      in
      assert_eq ~expected:true (undecided > 0 && undecided < 157);
      assert_eq ~expected:true (Warning_triggers.decided CoverageNoExactSplit);
      assert_eq ~expected:false (Warning_triggers.decided InlineNoExactSplit);
      assert_eq ~expected:false (Warning_triggers.decided ShadowingInTelescope));

  it "should find each mark in the source" (fun () ->
      assert_eq
        ~expected:(Some ("InvalidConstructorBlock", "data"))
        (refusal "InvalidConstructorBlock" "module M where\ndata _ where\n");
      assert_eq ~expected:None
        (refusal "InvalidConstructorBlock" "module M where\ndata D : Set\n");
      assert_eq
        ~expected:(Some ("UselessTactic", "@"))
        (refusal "UselessTactic" "module M where\nf : @0 Set → Set\n");
      assert_eq
        ~expected:(Some ("WithClauseProjectionFixityMismatch", "."))
        (refusal "WithClauseProjectionFixityMismatch"
           "module M where\nf (.x) = x\n");
      (* A dot inside a qualified name is not a mark. *)
      assert_eq ~expected:None
        (refusal "WithClauseProjectionFixityMismatch" "module M.N where\n");
      assert_eq
        ~expected:(Some ("InstanceArgWithExplicitArg", "⦃"))
        (refusal "InstanceArgWithExplicitArg" "module M where\nf : ⦃ A ⦄ → A\n");
      assert_eq
        ~expected:(Some ("InstanceNoOutputTypeName", "{"))
        (refusal "InstanceNoOutputTypeName" "module M where\nf : {{ A }} → A\n");
      assert_eq
        ~expected:(Some ("AbsurdPatternRequiresAbsentRHS", "("))
        (refusal "AbsurdPatternRequiresAbsentRHS" "module M where\nf ( ) = x\n");
      assert_eq ~expected:None
        (refusal "AbsurdPatternRequiresAbsentRHS" "module M where\nf (x) = x\n");
      assert_eq
        ~expected:(Some ("InlineNoExactSplit", "{-# INLINE\n  f #-}"))
        (refusal "InlineNoExactSplit" "module M where\n{-# INLINE\n  f #-}\n"))
