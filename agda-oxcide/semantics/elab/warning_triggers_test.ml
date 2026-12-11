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
