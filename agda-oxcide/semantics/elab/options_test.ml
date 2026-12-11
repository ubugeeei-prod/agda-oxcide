let describe, assert_eq = Test.(describe, assert_eq)

let () =
  describe "options" @@ fun it ->
  (* Apply each pragma in order, as the words of one OPTIONS pragma each. *)
  let parse pragmas =
    List.fold_left
      (fun options pragma ->
        Result.bind options (fun options ->
            Options.apply options (String.split_on_char ' ' pragma)
            |> Result.map fst))
      (Ok Options.default) pragmas
  in
  let options pragmas =
    match parse pragmas with
    | Ok options -> options
    | Error message -> failwith message
  in
  let error pragmas =
    match parse pragmas with Ok _ -> None | Error message -> Some message
  in
  let unsafe pragmas = Options.unsafe (options pragmas) in
  let unsupported pragmas = Options.unsupported (options pragmas) in
  let import current imported =
    Options.incompatible_import ~current:(options current)
      ~imported:(options imported) "M"
  in

  it "should reject options that Agda does not recognize" (fun () ->
      assert_eq ~expected:(Some "Unrecognized option: --foo")
        (error [ "--foo" ]);
      assert_eq ~expected:(Some "Unrecognized option: --without")
        (error [ "--without" ]);
      assert_eq ~expected:(Some "Unrecognized option: --no-safe")
        (error [ "--no-safe" ]);
      assert_eq ~expected:(Some "Unrecognized option: -x") (error [ "-x" ]);
      assert_eq ~expected:(Some "Bad option in pragma: foo") (error [ "foo" ]);
      assert_eq ~expected:(Some "Bad option in pragma: -") (error [ "-" ]);
      (* [--] ends the options, as in Agda's [getOpt]. *)
      assert_eq ~expected:None (error [ "--" ]);
      assert_eq ~expected:(Some "Bad option in pragma: --safe")
        (error [ "-- --safe" ]);
      assert_eq
        ~expected:(Some "Option error: option `-W' requires an argument FLAG")
        (error [ "-W" ]);
      assert_eq
        ~expected:(Some "Option error: option `-v' requires an argument N")
        (error [ "-v" ]);
      assert_eq
        ~expected:(Some "Option error: option `--no-flat-split' is ambiguous")
        (error [ "--no-flat-split" ]);
      assert_eq ~expected:(Some "Option --no-coverage-check has been removed")
        (error [ "--no-coverage-check" ]);
      assert_eq
        ~expected:
          (Some "Option error: option `--safe' doesn't allow an argument")
        (error [ "--safe=x" ]);
      assert_eq
        ~expected:
          (Some "Option error: option `--warning' requires an argument FLAG")
        (error [ "--warning" ]);
      assert_eq
        ~expected:
          (Some "Cluster counting has not been enabled in this build of Agda.")
        (error [ "--count-clusters" ]));

  it "should report what --safe forbids with Agda's message" (fun () ->
      assert_eq ~expected:None (unsafe [ "--safe --without-K" ]);
      assert_eq ~expected:None (unsafe [ "--sized-types" ]);
      assert_eq
        ~expected:
          (Some
             "[SafeFlagPragma] The --safe mode does not allow OPTIONS pragma \
              --sized-types")
        (unsafe [ "--safe --sized-types" ]);
      assert_eq
        ~expected:
          (Some
             "[SafeFlagPragma] The --safe mode does not allow OPTIONS pragmas \
              --cubical-compatible and --with-K")
        (unsafe [ "--safe --cubical-compatible --with-K" ]);
      (* --with-K before --cubical-compatible is not overridden by it. *)
      assert_eq ~expected:true
        (Option.is_some (unsafe [ "--safe --with-K --cubical-compatible" ]));
      assert_eq ~expected:None (unsafe [ "--safe --without-K --with-K" ]);
      assert_eq ~expected:None (unsafe [ "--safe --cubical-compatible" ]);
      (* Large indices are unsafe with forced-argument recursion, which is on
         by default. *)
      assert_eq
        ~expected:
          (Some
             "[SafeFlagPragma] The --safe mode does not allow OPTIONS pragmas \
              --large-indices and --forced-argument-recursion")
        (unsafe [ "--safe --large-indices" ]);
      assert_eq ~expected:None
        (unsafe [ "--safe --large-indices --no-forced-argument-recursion" ]);
      assert_eq ~expected:None
        (unsafe [ "--safe --no-termination-check --termination-check" ]);
      assert_eq
        ~expected:
          (Some
             "[SafeFlagPragma] The --safe mode does not allow OPTIONS pragmas \
              --no-positivity-check --type-in-type")
        (unsafe [ "--safe --type-in-type --no-positivity-check" ]);
      (* A later pragma decides with what the earlier ones set. *)
      assert_eq ~expected:true
        (Option.is_some (unsafe [ "--sized-types"; "--safe" ])));

  it "should report renamed options and -W problems as warnings" (fun () ->
      let warnings pragma =
        match
          Options.apply Options.default (String.split_on_char ' ' pragma)
        with
        | Ok (_, warnings) ->
            List.map (fun (warning, _) -> Warnings.name warning) warnings
        | Error message -> failwith message
      in
      assert_eq ~expected:[] (warnings "-WnoUserWarning --exact-split");
      assert_eq
        ~expected:[ "WarningProblem"; "WarningProblem"; "OptionRenamed" ]
        (warnings "-WnoFoo -WnoTerminationIssue --overlapping-instances"));

  it "should make warnings follow the options that govern them" (fun () ->
      let mode pragmas = Options.warning_mode (options pragmas) in
      let enabled pragmas warning = Warnings.enabled (mode pragmas) warning in
      assert_eq ~expected:false (enabled [] CoverageNoExactSplit);
      assert_eq ~expected:true
        (enabled [ "--exact-split" ] CoverageNoExactSplit);
      assert_eq ~expected:false
        (enabled
           [ "--exact-split -WnoCoverageNoExactSplit" ]
           CoverageNoExactSplit);
      assert_eq ~expected:true
        (enabled
           [ "-WnoCoverageNoExactSplit --exact-split" ]
           CoverageNoExactSplit);
      assert_eq ~expected:false
        (enabled
           [ "--no-termination-check -WTerminationIssue" ]
           TerminationIssue);
      assert_eq ~expected:true (enabled [ "-W ignore" ] TerminationIssue);
      assert_eq ~expected:false
        (enabled [ "--allow-unsolved-metas" ] UnsolvedMetaVariables));

  it "should name the first setting that agx does not implement" (fun () ->
      assert_eq ~expected:None (unsupported []);
      assert_eq ~expected:None
        (unsupported
           [
             "--safe --cubical-compatible --no-sized-types --no-guardedness";
             "--exact-split --no-exact-split --postfix-projections";
             "--warning=noUserWarning -WnoUnreachableClauses --show-implicit";
             "--termination-check --no-cumulativity --sized-types --guardedness";
           ]);
      assert_eq ~expected:(Some "--type-in-type")
        (unsupported [ "--type-in-type" ]);
      assert_eq ~expected:None (unsupported [ "--no-import-sorts" ]);
      assert_eq ~expected:(Some "--no-load-primitives")
        (unsupported [ "--no-load-primitives" ]);
      assert_eq ~expected:(Some "--lossy-unification")
        (unsupported [ "--experimental-lossy-unification" ]);
      (* Cubical Agda's implied --two-level is honoured, an explicit one is
         not. *)
      assert_eq ~expected:None (unsupported [ "--cubical" ]);
      assert_eq ~expected:None (unsupported [ "--erased-cubical --two-level" ]);
      assert_eq ~expected:(Some "--two-level") (unsupported [ "--two-level" ]);
      (* Pinned Agda 2.8.0 accepts each of these; their effects are not
         implemented. *)
      assert_eq ~expected:(Some "--confluence-check")
        (unsupported [ "--confluence-check" ]);
      assert_eq ~expected:(Some "--local-confluence-check")
        (unsupported [ "--local-confluence-check" ]);
      assert_eq ~expected:None
        (unsupported
           [
             "--local-confluence-check --confluence-check --no-confluence-check";
           ]);
      assert_eq ~expected:(Some "--no-syntactic-equality")
        (unsupported [ "--no-syntactic-equality" ]);
      assert_eq ~expected:(Some "--syntactic-equality")
        (unsupported [ "--syntactic-equality" ]);
      assert_eq ~expected:(Some "--syntactic-equality=3")
        (unsupported [ "--syntactic-equality=3" ]);
      assert_eq ~expected:(Some "--profile") (unsupported [ "--profile=all" ]);
      assert_eq ~expected:(Some "--verbose") (unsupported [ "-v 3" ]);
      assert_eq ~expected:(Some "--verbose") (unsupported [ "-v3" ]);
      (* Options that imply another are named by what they imply. *)
      assert_eq ~expected:(Some "--erase-record-parameters")
        (unsupported [ "--erase-record-parameters" ]);
      assert_eq ~expected:(Some "--cohesion") (unsupported [ "--flat-split" ]);
      assert_eq ~expected:(Some "--no-require-unique-meta-solutions")
        (unsupported [ "--no-require-unique-meta-solutions" ]);
      assert_eq ~expected:None (unsupported [ "--instance-search-depth 10" ]);
      assert_eq ~expected:None (unsupported [ "--termination-depth=2" ]);
      assert_eq ~expected:(Some "--termination-depth")
        (unsupported [ "--termination-depth=0" ]);
      assert_eq ~expected:None (unsupported [ "--no-qualified-instances" ]);
      assert_eq ~expected:(Some "--instance-search-depth")
        (unsupported [ "--instance-search-depth=deep" ]);
      assert_eq ~expected:None (unsupported [ "-Werror" ]);
      (* Erasure is implemented, also when --with-K turns it on after
         --cubical-compatible, and so are erased matches. *)
      assert_eq ~expected:None (unsupported [ "--erasure" ]);
      assert_eq ~expected:None (unsupported [ "--cubical-compatible --with-K" ]);
      assert_eq ~expected:None (unsupported [ "--erasure --erased-matches" ]);
      assert_eq ~expected:true (Options.erasure (options [ "--erasure" ]));
      assert_eq ~expected:false
        (Options.erased_matches (options [ "--erasure --without-K" ]));
      assert_eq ~expected:None (unsupported [ "--with-K --without-K" ]);
      assert_eq ~expected:true (Options.projection_like Options.default);
      assert_eq ~expected:false
        (Options.projection_like (options [ "--no-projection-like" ])));

  it "should start from Agda's default for every pragma flag" (fun () ->
      (* Pinned Agda 2.8.0's defaults. Spelling the default changes nothing;
         the other spelling is refused unless agx implements its effect. A
         lane that implements an option moves it to [honoured]. *)
      let honoured =
        [
          ("show-implicit", false);
          ("show-irrelevant", false);
          ("show-identity-substitutions", false);
          ("sized-types", false);
          ("guardedness", false);
          ("level-universe", false);
          ("prop", false);
          ("universe-polymorphism", true);
          ("import-sorts", true);
          ("postfix-projections", true);
          ("keep-pattern-variables", true);
          ("backtracking-instance-search", false);
          ("qualified-instances", true);
          ("main", true);
          ("caching", true);
          ("print-pattern-synonyms", true);
          ("projection-like", true);
          ("rewriting", false);
        ]
      and refused =
        [
          ("forced-argument-recursion", true);
          ("unicode", true);
          ("allow-unsolved-metas", false);
          ("allow-incomplete-matches", false);
          ("positivity-check", true);
          ("termination-check", true);
          ("type-in-type", false);
          ("omega-in-omega", false);
          ("cumulativity", false);
          ("two-level", false);
          ("cohesion", false);
          ("polarity", false);
          ("injective-type-constructors", false);
          ("irrelevant-projections", false);
          ("experimental-irrelevance", false);
          ("copatterns", true);
          ("pattern-matching", true);
          ("hidden-argument-puns", false);
          ("eta-equality", true);
          ("forcing", true);
          ("guarded", false);
          ("lossy-unification", false);
          ("infer-absurd-clauses", true);
          ("double-check", false);
          ("auto-inline", false);
          ("fast-reduce", true);
          ("call-by-name", false);
          ("load-primitives", true);
          ("allow-exec", false);
          ("save-metas", false);
          ("keep-covering-clauses", false);
          ("large-indices", false);
          ("experimental-lazy-instances", false);
        ]
      in
      let spell name value = (if value then "--" else "--no-") ^ name in
      let differing =
        List.concat_map
          (fun (expected, flags) ->
            List.concat_map
              (fun (name, default) ->
                let other = spell name (not default) in
                [
                  (spell name default, None);
                  (other, if expected then Some other else None);
                ]
                |> List.filter (fun (word, wanted) ->
                       unsupported [ word ] <> wanted)
                |> List.map fst)
              flags)
          [ (false, honoured); (true, refused) ]
      in
      assert_eq ~show:(String.concat " ") ~expected:[] differing;
      assert_eq ~expected:500 (Options.instance_search_depth Options.default);
      assert_eq ~expected:0
        (Options.instance_search_depth
           (options [ "--instance-search-depth=0" ]));
      assert_eq ~expected:12
        (Options.instance_search_depth
           (options [ "--instance-search-depth=12" ]));
      assert_eq ~expected:50 (Options.inversion_max_depth Options.default);
      assert_eq ~expected:10
        (Options.inversion_max_depth (options [ "--inversion-max-depth=10" ]));
      assert_eq ~expected:(Some "--inversion-max-depth")
        (Options.unsupported (options [ "--inversion-max-depth=-1" ]));
      assert_eq ~expected:1 (Options.termination_depth Options.default);
      assert_eq ~expected:3
        (Options.termination_depth (options [ "--termination-depth=3" ]));
      (* Options that imply others, as Agda's accessors report them. *)
      let cubical = options [ "--cubical" ] in
      assert_eq ~expected:(true, true, true)
        ( Options.cubical_compatible cubical,
          Options.without_k cubical,
          Options.two_level cubical );
      assert_eq ~expected:true
        (Options.backtracking_instance_search
           (options [ "--overlapping-instances" ]));
      assert_eq ~expected:false
        (Options.import_sorts (options [ "--no-load-primitives" ]));
      assert_eq ~expected:true
        (Warnings.enabled (Options.warning_mode Options.default) CoverageIssue);
      assert_eq ~expected:false
        (Warnings.enabled
           (Options.warning_mode (options [ "--allow-incomplete-matches" ]))
           CoverageIssue);
      assert_eq ~expected:false (Options.safe Options.default);
      assert_eq ~expected:false (Options.without_k Options.default);
      assert_eq ~expected:false (Options.cubical_compatible Options.default);
      let d = Options.default in
      assert_eq
        ~expected:(false, false, false, true, true, true, true, false, false)
        Options.
          ( guardedness d,
            level_universe d,
            prop d,
            universe_polymorphism d,
            import_sorts d,
            postfix_projections d,
            qualified_instances d,
            backtracking_instance_search d,
            two_level d ));

  it "should decide imports with Agda's infective and coinfective options"
    (fun () ->
      assert_eq ~expected:None (import [ "--safe" ] [ "--safe --without-K" ]);
      assert_eq
        ~expected:
          (Some
             "[CoInfectiveImport] Importing module M not using the --safe flag \
              from a module which does.")
        (import [ "--safe" ] []);
      assert_eq ~expected:None (import [] [ "--safe" ]);
      assert_eq
        ~expected:
          (Some
             "[CoInfectiveImport] Importing module M not using the --without-K \
              flag from a module which does.")
        (import [ "--without-K" ] []);
      assert_eq
        ~expected:
          (Some
             "[CoInfectiveImport] Importing module M not using the \
              --cubical-compatible flag from a module which does.")
        (import [ "--cubical-compatible" ] [ "--without-K" ]);
      (* With K on both sides and without --safe, --cubical-compatible does
         not spread. *)
      assert_eq
        ~expected:
          (Some
             "[CoInfectiveImport] Importing module M not using the --without-K \
              flag from a module which does.")
        (import [ "--cubical-compatible" ] []);
      assert_eq ~expected:None (import [ "--cubical-compatible --with-K" ] []);
      assert_eq
        ~expected:
          (Some
             "[InfectiveImport] Importing module M using the --sized-types \
              flag from a module which does not.")
        (import [] [ "--sized-types" ]);
      assert_eq ~expected:None (import [ "--guardedness" ] [ "--guardedness" ]);
      (* Pinned Agda 2.8.0 refuses both imports. *)
      assert_eq
        ~expected:
          (Some
             "[CoInfectiveImport] Importing module M not using the \
              --no-universe-polymorphism flag from a module which does.")
        (import [ "--no-universe-polymorphism" ] []);
      assert_eq
        ~expected:
          (Some
             "[CoInfectiveImport] Importing module M not using the \
              --no-cumulativity flag from a module which does.")
        (import [] [ "--cumulativity" ]);
      (* Agda's --with-K turns erased matches back on after
         --cubical-compatible turned them off, which enables erasure. *)
      assert_eq
        ~expected:
          (Some
             "[InfectiveImport] Importing module M using the --erasure flag \
              from a module which does not.")
        (import [] [ "--cubical-compatible --with-K" ]);
      assert_eq ~expected:None
        (import [ "--erasure" ] [ "--cubical-compatible --with-K" ]))
