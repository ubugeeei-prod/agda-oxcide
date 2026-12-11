let describe, equal_string, require = Test.(describe, equal_string, require)
let failf = Test.failf

type expectation =
  | Check of (int, string) result
  | Hir of string list
  | Lossless of string

let cases =
  [
    ( ".x/fixtures/git/agda2hs/lib/base/Haskell/Data/Ord.agda",
      [
        ".x/fixtures/git/agda2hs/lib/base";
        ".x/fixtures/git/agda2hs/lib/containers/agda";
      ],
      Check
        (Error
           ".x/fixtures/git/agda2hs/lib/base/Haskell/Prelude.agda:98:17: \
            typing: expected an expression\n") );
    ( ".x/fixtures/git/agda2hs/lib/base/Haskell/Law/Applicative.agda",
      [
        ".x/fixtures/git/agda2hs/lib/base";
        ".x/fixtures/git/agda2hs/lib/containers/agda";
      ],
      Check
        (Error
           ".x/fixtures/git/agda2hs/lib/base/Haskell/Prim.agda:26:3: typing: \
            unsupported: erasure checking\n") );
    ( ".x/fixtures/git/agda_categories/src/Categories/2-Category.agda",
      [
        ".x/fixtures/git/agda_categories/src";
        ".x/fixtures/git/standard_library/src";
      ],
      Check
        (Error
           ".x/fixtures/git/agda_categories/src/Categories/Functor/Construction/Constant.agda:33:12: \
            typing: unsolved metavariable: this implicit argument cannot be \
            inferred\n") );
    ( ".x/fixtures/git/agda_categories/src/Categories/Bicategory/Construction/Spans.agda",
      [
        ".x/fixtures/git/agda_categories/src";
        ".x/fixtures/git/standard_library/src";
      ],
      Check
        (Error
           ".x/fixtures/git/agda_categories/src/Categories/Functor/Construction/Constant.agda:33:12: \
            typing: unsolved metavariable: this implicit argument cannot be \
            inferred\n") );
    ( ".x/fixtures/git/agda_categories/src/Categories/Category/CMonoidEnriched.agda",
      [
        ".x/fixtures/git/agda_categories/src";
        ".x/fixtures/git/standard_library/src";
      ],
      Check
        (Error
           ".x/fixtures/git/agda_categories/src/Categories/Category/CMonoidEnriched.agda:30:3: \
            typing: this declaration cannot stand before the last field of a \
            record\n") );
    ( ".x/fixtures/git/agda_categories/src/Categories/Category/Construction/Path.agda",
      [
        ".x/fixtures/git/agda_categories/src";
        ".x/fixtures/git/standard_library/src";
      ],
      Check (Ok 55) );
    ( ".x/fixtures/git/agda_categories/src/Categories/Category/Instance/FinCatShapes.agda",
      [
        ".x/fixtures/git/agda_categories/src";
        ".x/fixtures/git/standard_library/src";
      ],
      Check
        (Error
           ".x/fixtures/git/agda_categories/src/Categories/Utils/EqReasoning.agda:39:22: \
            typing: cannot match on a value of type _45949 ℓa ℓb ℓr ℓs A B R S \
            a b c d x y z w f g eq₁ eq₂ eq₃ eq₄: it is not a defined datatype\n")
    );
    ( ".x/fixtures/git/agda_categories/src/Categories/Category/Instance/Simplex.agda",
      [
        ".x/fixtures/git/agda_categories/src";
        ".x/fixtures/git/standard_library/src";
      ],
      Check (Ok 80) );
    ( ".x/fixtures/git/agda_categories/src/Categories/Multi/Category/Indexed.agda",
      [
        ".x/fixtures/git/agda_categories/src";
        ".x/fixtures/git/standard_library/src";
      ],
      Check
        (Error
           ".x/fixtures/git/agda_categories/src/Categories/Multi/Category/Indexed.agda:30:54: \
            typing: x0 .fst , x0 .fst !=< x0\n") );
    ( ".x/fixtures/git/agda_categories/src/Categories/Functor/Properties.agda",
      [
        ".x/fixtures/git/agda_categories/src";
        ".x/fixtures/git/standard_library/src";
      ],
      Check (Ok 541) );
    ( ".x/fixtures/git/agda_categories/src/Categories/Morphism/IsoEquiv.agda",
      [
        ".x/fixtures/git/agda_categories/src";
        ".x/fixtures/git/standard_library/src";
      ],
      Check (Ok 113) );
    ( ".x/fixtures/git/agda_categories/src/Categories/Object/Initial.agda",
      [
        ".x/fixtures/git/agda_categories/src";
        ".x/fixtures/git/standard_library/src";
      ],
      Check (Ok 202) );
    ( ".x/fixtures/git/cubical/Cubical/Data/Int/Divisibility.agda",
      [ ".x/fixtures/git/cubical" ],
      Check
        (Error
           ".x/fixtures/git/cubical/Cubical/Core/Primitives.agda:8:1: typing: \
            module not found: Agda.Builtin.Cubical.Path\n") );
    ( ".x/fixtures/git/cubical/Cubical/Displayed/Auto.agda",
      [ ".x/fixtures/git/cubical" ],
      Check
        (Error
           ".x/fixtures/git/cubical/Cubical/Displayed/Auto.agda:6:1: typing: \
            unsupported: option --no-exact-split\n") );
    ( ".x/fixtures/git/standard_library/src/Algebra/Morphism/Construct/Composition.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check (Ok 2401) );
    ( ".x/fixtures/git/standard_library/src/Algebra/Morphism/Construct/Terminal.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check (Ok 28) );
    ( ".x/fixtures/git/standard_library/src/Algebra/Properties/CommutativeMonoid/Sum.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check
        (Error
           ".x/fixtures/git/standard_library/src/Data/Vec/Functional/Relation/Binary/Pointwise/Properties.agda:128:19: \
            typing: the type of the generated with-function is not \
            well-formed: an unsolved metavariable\n") );
    ( ".x/fixtures/git/standard_library/src/Algebra/Properties/CommutativeSemiring/Binomial.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check
        (Error
           ".x/fixtures/git/standard_library/src/Data/Nat/Combinatorics/Specification.agda:121:30: \
            typing: div-helper 0 (_50085 n k k≤n) (n P′ k) (_50085 n k k≤n) ≡ \
            div-helper 0 (_50085 n k k≤n) (((n - k) !) / _) (_50085 n k k≤n) \
            !=< ((k !) / _) ≡ ((k !) / _)\n") );
    ( ".x/fixtures/git/standard_library/src/Data/Char/Properties.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check (Ok 47) );
    ( ".x/fixtures/git/standard_library/src/Data/Container/Any.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check
        (Error
           ".x/fixtures/git/standard_library/src/Data/Container/Combinator/Properties.agda:44:62: \
            typing: x0 .fst , (< (λ x → x0 .snd x .fst) , curry x6 x5 x2 (x4 \
            .Position (x0 .fst)) (λ x → x3 .Position (x0 .snd x .fst)) (λ x → \
            x1) (λ x → x0 .snd (x .fst) .snd (x .snd)) >) !=< x0\n") );
    ( ".x/fixtures/git/standard_library/src/Data/Container/Indexed/Relation/Binary/Equality/Setoid.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check
        (Error
           ".x/fixtures/git/standard_library/src/Data/Container/Indexed/Relation/Binary/Pointwise.agda:43:7: \
            typing: cannot decide whether the constructor refl applies: _ .fst \
            ≟ _ .fst\n") );
    ( ".x/fixtures/git/standard_library/src/Data/Fin/Show.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check (Ok 3) );
    ( ".x/fixtures/git/standard_library/src/Data/Graph/Acyclic.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check (Ok 45) );
    ( ".x/fixtures/git/standard_library/src/Data/List/Instances.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check
        (Error
           ".x/fixtures/git/standard_library/src/Relation/Binary/TypeClasses.agda:13:25: \
            typing: unexpected hidden argument\n") );
    ( ".x/fixtures/git/standard_library/src/Data/List/Membership/Propositional/Properties.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check (Ok 147) );
    ( ".x/fixtures/git/standard_library/src/Data/List/Membership/Setoid/Properties.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check (Ok 451) );
    ( ".x/fixtures/git/standard_library/src/Data/List/Relation/Binary/Sublist/DecPropositional.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check (Ok 60) );
    ( ".x/fixtures/git/standard_library/src/Data/List/Relation/Ternary/Interleaving/Propositional.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check
        (Error
           ".x/fixtures/git/standard_library/src/Data/List/Relation/Binary/Permutation/Propositional/Properties.agda:393:25: \
            typing: unsolved metavariable: this implicit argument cannot be \
            inferred\n") );
    ( ".x/fixtures/git/standard_library/src/Data/Nat/Show.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check (Ok 16) );
    ( ".x/fixtures/git/standard_library/src/Data/Product/Effectful/Right.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check (Ok 83) );
    ( ".x/fixtures/git/standard_library/src/Data/Product/Relation/Binary/Pointwise/Dependent/WithK.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check (Ok 5) );
    ( ".x/fixtures/git/standard_library/src/Data/Rational/Unnormalised.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check
        (Error
           ".x/fixtures/git/standard_library/src/Data/Rational/Unnormalised/Base.agda:160:19: \
            typing: the module does not export pos\n") );
    ( ".x/fixtures/git/standard_library/src/Data/Record.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check
        (Error
           ".x/fixtures/git/standard_library/src/Data/Record.agda:52:13: \
            typing: Signature is not strictly positive: it occurs to the left \
            of an arrow or under an unknown operator in the constructor _,_∶_\n")
    );
    ( ".x/fixtures/git/standard_library/src/Data/String/Properties.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check (Ok 27) );
    ( ".x/fixtures/git/standard_library/src/Data/Tree/AVL/Indexed.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check (Ok 84) );
    ( ".x/fixtures/git/standard_library/src/Data/Vec/Effectful/Foldable.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check (Ok 9) );
    ( ".x/fixtures/git/standard_library/src/Data/Vec/Relation/Binary/Equality/Cast.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check (Ok 17) );
    ( ".x/fixtures/git/standard_library/src/Data/Word64/Base.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check (Ok 4) );
    ( ".x/fixtures/git/standard_library/src/Data/Word64/Properties.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check (Ok 17) );
    ( ".x/fixtures/git/standard_library/src/Function/HalfAdjointEquivalence.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check (Ok 28) );
    ( ".x/fixtures/git/standard_library/src/Relation/Binary/HeterogeneousEquality/Quotients.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check (Ok 149) );
    ( ".x/fixtures/git/standard_library/src/Relation/Binary/Indexed/Homogeneous/Definitions.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check (Ok 10) );
    ( ".x/fixtures/git/standard_library/src/Relation/Binary/Properties/StrictTotalOrder.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check (Ok 111) );
    ( ".x/fixtures/git/standard_library/src/Text/Regex/Base.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Check (Ok 35) );
    ("agda-oxcide/semantics/elab/binders.agda", [], Check (Ok 25));
    ( ".x/fixtures/git/standard_library/src/Data/List/Kleene/AsList.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Hir
        [
          "fn @Data.List.Kleene.AsList.scanr";
          "fn @Data.List.Kleene.AsList.scanl";
        ] );
    ( ".x/fixtures/git/standard_library/src/Function/Strict.agda",
      [ ".x/fixtures/git/standard_library/src" ],
      Hir [ "fn @\"Function.Strict._$!_"; "fn @\"Function.Strict._!|>_" ] );
    ( "agda-oxcide/lint/lint.agda",
      [],
      Hir [ "data @lint._≤_"; "ctor #lint.z≤n" ] );
    ( "agda-oxcide/semantics/core/rename.agda",
      [],
      Hir [ "fn @\"rename._⟨_⟩"; "fn @rename.map" ] );
    ( "agda-oxcide/semantics/core/unify.agda",
      [],
      Hir [ "fn @unify.add-left"; "fn @unify.add-right" ] );
    ( "agda-oxcide/semantics/elab/expression.agda",
      [],
      Hir
        [
          "fn @expression.InferredLocal.id";
          "fn @expression.InferredLocal.apply-first";
        ] );
    ( "agda-oxcide/semantics/elab/operators.agda",
      [],
      Hir [ "fn @operators.foldl"; "fn @operators._∷ʳ_" ] );
    ( "agda-oxcide/semantics/elab/patterns.agda",
      [],
      Hir
        [
          "fn @patterns.LiteralPatterns.classify";
          "fn @patterns.LiteralPatterns.character";
        ] );
    ( "agda-oxcide/semantics/elab/telescopes.agda",
      [],
      Hir [ "fn @telescopes.Apply.apply"; "fn @telescopes.two-universes" ] );
    ( "agda-oxcide/semantics/library/library.agda",
      [],
      Hir
        [
          "fn @\"library.+-∸-cancel";
          "fn @library.∸-self";
          " = char-is-hex-digit\n";
          " = string-equal\n";
          "[builtin=nat-div-helper]";
        ] );
    ( ".x/fixtures/git/agda/src/data/lib/prim/Agda/Builtin/Char/Properties.agda",
      [],
      Lossless "" );
    ( ".x/fixtures/git/agda2hs/lib/base/Haskell/Control/Exception.agda",
      [],
      Lossless "" );
    ( ".x/fixtures/git/agda_categories/src/Categories/Category/Unbundled/Properties.agda",
      [],
      Lossless "" );
    ( ".x/fixtures/git/agda_categories/src/Categories/Diagram/End/Properties.agda",
      [],
      Lossless "" );
    ( ".x/fixtures/git/cubical/Cubical/Foundations/Cubes/Base.agda",
      [],
      Lossless
        ".x/fixtures/git/cubical/Cubical/Foundations/Cubes/Base.agda:31:1: \
         syntax: unsupported syntax: declaration interleaved\n" );
    ( ".x/fixtures/git/standard_library/src/Algebra/Construct/Initial.agda",
      [],
      Lossless "" );
    ( ".x/fixtures/git/standard_library/src/Data/List/Fresh.agda",
      [],
      Lossless "" );
    ( ".x/fixtures/git/standard_library/src/Data/Vec/Relation/Binary/Pointwise/Extensional.agda",
      [],
      Lossless "" );
    ( ".x/fixtures/git/standard_library/src/Tactic/RingSolver/Core/Polynomial/Homomorphism/Addition.agda",
      [],
      Lossless "" );
    ("agda-oxcide/semantics/elab/auxiliary.agda", [], Lossless "");
    ("agda-oxcide/semantics/elab/declarations.agda", [], Lossless "");
    ("agda-oxcide/semantics/elab/expression.agda", [], Lossless "");
    ("agda-oxcide/semantics/elab/records.agda", [], Lossless "");
    ("agda-oxcide/semantics/library/library.agda", [], Lossless "");
  ]

let syntax_sources =
  [
    ("module M", "<stdin>:1:9: syntax: expected module where\n");
    ("infixr 4. _⊗_", "<stdin>:1:9: syntax: expected an operator name\n");
    ("f : ∀ (let X = A) (let Y = X) → Set", "");
    ("f : A → .", "<stdin>:1:10: syntax: expected a dotted term\n");
    ( "A : Set\nmodule Q where\n  A : Set\n}",
      "<stdin>:4:1: syntax: unexpected token after the module\n" );
    ( "module _ = M",
      "<stdin>:1:12: syntax: a module alias needs an unqualified name\n" );
    ( "data D",
      "<stdin>:1:7: syntax: expected a datatype signature or definition\n" );
    ( "record R",
      "<stdin>:1:9: syntax: expected a record signature or definition\n" );
    ("A : Set\nmodule", "<stdin>:2:7: syntax: expected a module name\n");
    ( "A : Set\nopen module M",
      "<stdin>:2:14: syntax: expected a module application\n" );
    ("infixl", "<stdin>:1:7: syntax: expected a fixity level\n");
    ("infixl nope _+_", "<stdin>:1:1: syntax: invalid fixity level\n");
    ("infixl 4 .5 _+_", "<stdin>:1:10: syntax: expected an operator name\n");
    ( "A : Set\nf = record { M.x = a }",
      "<stdin>:2:14: syntax: expected an unqualified field name\n" );
    ( "f = record { 1 }",
      "<stdin>:1:14: syntax: expected a record field or module name\n" );
    ("f = λ where", "<stdin>:1:12: syntax: expected lambda clauses\n");
    ("f = λ { → x }", "<stdin>:1:9: syntax: expected a lambda clause pattern\n");
    ("f = λ { (x → y) → x }", "");
    ("f i (i = i0) = λ { (j ∨ ~ i = i1) → x }", "");
    ( "f : ∀ (open module M = Q) → Set",
      "<stdin>:1:8: syntax: expected a module opening in the telescope\n" );
    ( "f : ∀ (let X = A in X) → Set",
      "<stdin>:1:7: syntax: expected a telescope binding\n" );
    ("f : ∀ .1 → Set", "<stdin>:1:8: syntax: expected an irrelevant binder\n");
    ("f = let x = x", "<stdin>:1:14: syntax: expected in\n");
    ("f = g { M.x = x }", "<stdin>:1:13: syntax: expected a named argument\n");
    ( "f x using y = y",
      "<stdin>:1:11: syntax: a using binding needs a left arrow\n" );
    ("f = .. a", "");
    ("open _", "<stdin>:1:6: syntax: expected a module name\n");
    ("module _ where\nA : Set", "");
    ( "postulate F : (A : Set) → Set\nf = λ { (",
      "<stdin>:2:10: syntax: expected an expression\n" );
    ( "open import Agda.Builtin.Nat using (zero; suc; _+_; _-_; _*_; _=",
      "<stdin>:1:63: lexical: invalid Agda name\n" );
    ("module", "<stdin>:1:7: syntax: expected a module name\n");
    ( "f : {A : Set} → A → A\nf a with p a in eq\n..",
      "<stdin>:3:3: syntax: expected a dotted term\n" );
    ("module M", "<stdin>:1:9: syntax: expected module where\n");
    ( "module M (",
      "<stdin>:1:10: syntax: unsupported syntax: pattern-matching binder\n" );
    ( "record R",
      "<stdin>:1:9: syntax: expected a record signature or definition\n" );
    ( "record R (A : Set) : Set where\n  constructor mk\n  in",
      "<stdin>:3:3: syntax: unexpected token after the module\n" );
    ("open", "<stdin>:1:5: syntax: expected a module name\n");
    ("open import", "<stdin>:1:12: syntax: expected a module name\n");
    ( "open import A using (x; module N) hiding (y) renaming (f to g) public\n\
       module N (A : Set) =",
      "<stdin>:2:21: syntax: expected an expression\n" );
    ( "f : {A : Set} → A → A\nf a with p a in eq\n... | x rewrite eq = let",
      "<stdin>:3:25: syntax: expected in\n" );
    ( "data B",
      "<stdin>:1:7: syntax: expected a datatype signature or definition\n" );
    ( "postulate F : (A : Set) → Set\nf = λ { (suc n) → n ;",
      "<stdin>:2:22: syntax: expected a lambda clause pattern\n" );
    ( "postulate F : (A : Set) → Set\n\
       f = λ { (suc n) → n ; zero → zero }\n\
       g = record {",
      "<stdin>:3:13: syntax: expected a record field or module name\n" );
    ("unquoteDecl f g = m (quote h) quoteTerm unquote\nmacro\n  m = n", "");
    ( "unquoteDecl data D = m",
      "<stdin>:1:13: syntax: unsupported syntax: unquoteDecl data\n" );
    ( "{-# OPTIONS --safe --without-K #-",
      "<stdin>:1:1: lexical: unterminated block comment\n" );
  ]

let () =
  let executable, shard, shards =
    match Array.to_list Sys.argv with
    | [ _; executable ] -> (executable, 1, 1)
    | [ _; executable; shard; shards ] -> (
        match (int_of_string_opt shard, int_of_string_opt shards) with
        | Some shard, Some shards when shard >= 1 && shard <= shards ->
            (executable, shard, shards)
        | _ -> failf "expected a shard index between 1 and the shard count")
    | _ -> failf "expected the checker executable and optional SHARD COUNT"
  in
  let executable = Filename.concat (Sys.getcwd ()) executable in
  let suite =
    if shards = 1 then "pinned source conformance"
    else Printf.sprintf "pinned source conformance %d/%d" shard shards
  in
  let select offset entries =
    List.filteri
      (fun index _ -> (offset + index) mod shards = shard - 1)
      entries
  in
  describe suite @@ fun it ->
  let root =
    match
      (Sys.getenv_opt "AGX_CONFORMANCE_ROOT", Sys.getenv_opt "DUNE_SOURCEROOT")
    with
    | Some root, _ | None, Some root -> root
    | None, None ->
        failf "expected a conformance workspace root from the test action"
  in
  Unix.chdir root;
  let tree_bytes dump =
    let rows = String.split_on_char '\n' dump in
    let output = Buffer.create 1024 in
    let rec leaves = function
      | row :: rest when String.starts_with ~prefix:"    " row ->
          let first = String.index row '"' + 1 in
          let payload = String.sub row first (String.length row - first - 1) in
          Buffer.add_string output (Scanf.unescaped payload);
          leaves rest
      | _ -> Buffer.contents output
    in
    match rows with
    | "agx-ir lossless v1" :: "tree" :: root :: rest
      when String.starts_with ~prefix:"  root " root ->
        leaves rest
    | _ -> failf "expected a lossless tree"
  in
  List.iter
    (fun (file, includes, expectation) ->
      let action, arguments, status =
        match expectation with
        | Check (Ok _) -> ("check", [ "check" ], 0)
        | Check (Error _) -> ("check", [ "check" ], 1)
        | Hir _ -> ("dump HIR", [ "dump"; "hir" ], 0)
        | Lossless error ->
            ("dump syntax", [ "dump"; "lossless" ], if error = "" then 0 else 1)
      in
      it
        ("should " ^ action ^ " for " ^ file)
        (fun () ->
          let includes =
            List.concat_map
              (fun directory -> [ "--include"; directory ])
              includes
          in
          let result =
            (* The bound is for runaway checks. Pinned categories modules
               take about five CPU seconds, and a loaded machine can stretch
               that past fifteen seconds of wall time. *)
            Exec.run ~timeout:60.
              ~max_output:(2 * 1024 * 1024)
              ((executable :: arguments)
              @ [ "--diagnostics"; "compact"; "--color"; "never" ]
              @ includes @ [ file ])
          in
          require
            (result.status = Exec.Exited status)
            (Printf.sprintf "expected exit %d, got %s with diagnostics %S"
               status
               (match result.status with
               | Exec.Exited code -> "exit " ^ string_of_int code
               | Exec.Signaled signal -> "signal " ^ string_of_int signal
               | Exec.Timed_out -> "a timeout")
               result.stderr);
          match expectation with
          | Check (Ok count) ->
              let expected =
                Printf.sprintf "checked %s (%d definitions)\n" file count
              in
              equal_string ~expected result.stdout;
              equal_string ~expected:"" result.stderr
          | Check (Error message) ->
              equal_string ~expected:message result.stderr;
              equal_string ~expected:"" result.stdout
          | Hir fragments ->
              equal_string ~expected:"" result.stderr;
              require
                (String.starts_with ~prefix:"agx-ir hir v2\n" result.stdout)
                "expected versioned HIR";
              List.iter
                (fun fragment ->
                  require
                    (Test.contains result.stdout fragment)
                    (Printf.sprintf "missing HIR fragment %S" fragment))
                fragments
          | Lossless error ->
              equal_string ~expected:error result.stderr;
              let expected =
                In_channel.with_open_bin file In_channel.input_all
              in
              equal_string ~expected (tree_bytes result.stdout)))
    (select 0 cases);
  List.iter
    (fun (source, error) ->
      it
        (Printf.sprintf "should preserve the source %S in the syntax dump"
           source) (fun () ->
          let result =
            Exec.run ~input:source
              [
                executable;
                "dump";
                "lossless";
                "--diagnostics";
                "compact";
                "--color";
                "never";
                "-";
              ]
          in
          let status = if error = "" then 0 else 1 in
          require
            (result.status = Exec.Exited status)
            "unexpected syntax dump status";
          equal_string ~expected:error result.stderr;
          equal_string ~expected:source (tree_bytes result.stdout)))
    (select (List.length cases) syntax_sources)
