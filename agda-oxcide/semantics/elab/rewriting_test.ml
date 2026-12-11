let describe = Test.describe

open Source_cases

let () =
  describe "rewriting" @@ fun it ->
  let rewriting = "{-# OPTIONS --rewriting #-}\n" in
  let fatal = "{-# OPTIONS --rewriting --warning=error #-}\n" in
  let relation = "open import Agda.Builtin.Equality.Rewrite\n" in
  (* The prelude renames, which --warning=error refuses. *)
  let fatal_rejects body fragment =
    rejects ~bare:true ~options:fatal
      ("module test where\n\
        open import Agda.Builtin.Nat\n\
        open import Agda.Builtin.Equality\n\
        open import Agda.Builtin.List\n\
        ℕ : Set\n\
        ℕ = Nat\n" ^ relation ^ body)
      fragment
  in
  it "should make a postulate compute by its rules" (fun () ->
      accepts ~options:rewriting
        (relation
       ^ "postulate\n\
         \  double : ℕ → ℕ\n\
         \  double-z : double zero ≡ zero\n\
         \  double-s : (n : ℕ) → double (suc n) ≡ suc (suc (double n))\n\
          {-# REWRITE double-z double-s #-}\n\
          four : double 2 ≡ 4\n\
          four = refl\n");
      (* A rule of arity zero rewrites a type. *)
      accepts ~options:rewriting
        (relation
       ^ "postulate\n\
         \  A : Set\n\
         \  A-ℕ : A ≡ ℕ\n\
          {-# REWRITE A-ℕ #-}\n\
          a : A\n\
          a = zero\n");
      (* Extra arguments are applied to the right-hand side. *)
      accepts ~options:rewriting
        (relation
       ^ "postulate\n\
         \  f : ℕ → ℕ → ℕ\n\
         \  g : ℕ → ℕ → ℕ\n\
         \  f-g : (n : ℕ) → f n ≡ g n\n\
          {-# REWRITE f-g #-}\n\
          same : (m n : ℕ) → f m n ≡ g m n\n\
          same m n = refl\n"));
  it "should rewrite a function where its clauses are stuck" (fun () ->
      accepts ~options:rewriting
        (relation
       ^ "cong : {A B : Set} (f : A → B) {x y : A} → x ≡ y → f x ≡ f y\n\
          cong f refl = refl\n\
          +zero : {m : ℕ} → m + zero ≡ m\n\
          +zero {zero} = refl\n\
          +zero {suc m} = cong suc +zero\n\
          +suc : {m n : ℕ} → m + suc n ≡ suc (m + n)\n\
          +suc {zero} = refl\n\
          +suc {suc m} = cong suc +suc\n\
          {-# REWRITE +zero +suc #-}\n\
          +comm : {m n : ℕ} → m + n ≡ n + m\n\
          +comm {zero} = refl\n\
          +comm {suc m} = cong suc (+comm {m = m})\n\
          literal : (m : ℕ) → m + 3 ≡ suc (suc (suc m))\n\
          literal m = refl\n");
      (* Without the rules the same proof fails. *)
      rejects "+right : (m : ℕ) → m + zero ≡ m\n+right m = refl\n" "!=<");
  it "should match literals, successors, and records with eta" (fun () ->
      let source =
        relation
        ^ "postulate\n\
          \  f : ℕ → ℕ\n\
          \  f-2 : f 2 ≡ 0\n\
          \  f-s : (n : ℕ) → f (suc (suc (suc n))) ≡ n\n\
           {-# REWRITE f-2 f-s #-}\n\
           two : f (suc (suc zero)) ≡ 0\n\
           two = refl\n\
           five : f 5 ≡ 2\n\
           five = refl\n\
           opened : (n : ℕ) → f (suc (suc (suc n))) ≡ n\n\
           opened n = refl\n\
           record P : Set where\n\
          \  constructor _,_\n\
          \  field\n\
          \    fst snd : ℕ\n\
           postulate\n\
          \  h : P → ℕ\n\
          \  h-pair : (m n : ℕ) → h (m , n) ≡ m + n\n\
           {-# REWRITE h-pair #-}\n\
           eta : (p : P) → h p ≡ P.fst p + P.snd p\n\
           eta p = refl\n"
      in
      accepts ~options:rewriting source;
      rejects ~options:rewriting
        (relation
       ^ "postulate\n\
         \  f : ℕ → ℕ\n\
         \  f-2 : f 2 ≡ 0\n\
          {-# REWRITE f-2 #-}\n\
          three : f 3 ≡ 0\n\
          three = refl\n")
        "!=<";
      rejects ~options:rewriting
        (relation
       ^ "postulate\n\
         \  f : ℕ → ℕ\n\
         \  f-2 : f 2 ≡ 0\n\
          {-# REWRITE f-2 #-}\n\
          other : (n : ℕ) → f (suc n) ≡ 0\n\
          other n = refl\n")
        "!=<");
  it "should match text literals and wait for missing arguments" (fun () ->
      accepts ~options:rewriting
        (relation
       ^ "open import Agda.Builtin.String\n\
          postulate\n\
         \  s : String → ℕ\n\
         \  s-a : s \"a\" ≡ 1\n\
          {-# REWRITE s-a #-}\n\
          a : s \"a\" ≡ 1\n\
          a = refl\n\
          g : String → ℕ\n\
          g = s\n\
          via : g \"a\" ≡ 1\n\
          via = refl\n");
      rejects ~options:rewriting
        (relation
       ^ "open import Agda.Builtin.String\n\
          postulate\n\
         \  s : String → ℕ\n\
         \  s-a : s \"a\" ≡ 1\n\
          {-# REWRITE s-a #-}\n\
          b : s \"b\" ≡ 1\n\
          b = refl\n")
        "!=<");
  it "should try the newest rule first" (fun () ->
      let rules order =
        "postulate\n\
        \  f : ℕ → ℕ\n\
        \  f-0 : f zero ≡ 0\n\
        \  f-1 : (n : ℕ) → f n ≡ 1\n\
         {-# REWRITE " ^ order ^ " #-}\n"
      in
      accepts ~options:rewriting
        (relation ^ rules "f-0 f-1" ^ "one : f zero ≡ 1\none = refl\n");
      (* Agda checks every rule of a pragma before adding any, so f-1 does
         not rewrite the left-hand side of f-0, which is tried first. *)
      accepts ~options:rewriting
        (relation ^ rules "f-1 f-0" ^ "zero' : f zero ≡ 0\nzero' = refl\n");
      rejects ~options:rewriting
        (relation ^ rules "f-1 f-0" ^ "one : f zero ≡ 1\none = refl\n")
        "!=<";
      (* A rule of an earlier pragma does rewrite it. *)
      fatal_rejects
        (rules "f-1 #-}\n{-# REWRITE f-0")
        "[RewriteLHSReduces] f-0 is not a legal rewrite rule, since the \
         left-hand side f zero reduces to 1");
  it "should compare the occurrences of a repeated variable" (fun () ->
      let rules =
        relation
        ^ "postulate\n\
          \  f : ℕ → ℕ → ℕ\n\
          \  f-any : (x y : ℕ) → f x y ≡ 1\n\
          \  f-diag : (x : ℕ) → f x x ≡ 0\n\
          \  q : ℕ\n\
          \  j : ℕ → ℕ\n\
           {-# REWRITE f-any f-diag #-}\n"
      in
      (* Each equation is checked against pinned Agda 2.8.0: equal
         literals, a literal and successors, equal successors; then
         distinct literals, constructors, variables, and a postulate, which
         fall through to f-any. *)
      accepts ~options:rewriting
        (rules
       ^ "a : f 2 2 ≡ 0\n\
          a = refl\n\
          c : f 2 (suc (suc zero)) ≡ 0\n\
          c = refl\n\
          d : (n : ℕ) → f (suc n) (suc n) ≡ 0\n\
          d n = refl\n\
          b : f 2 3 ≡ 1\n\
          b = refl\n\
          e : (n : ℕ) → f zero (suc n) ≡ 1\n\
          e n = refl\n\
          g : (n m : ℕ) → f n m ≡ 1\n\
          g n m = refl\n\
          h : (n : ℕ) → f n q ≡ 1\n\
          h n = refl\n\
          l : (n : ℕ) → f 3 n ≡ 1\n\
          l n = refl\n\
          m : (n : ℕ) → f (suc n) 3 ≡ 1\n\
          m n = refl\n\
          s : (n : ℕ) → f (j n) (j n) ≡ 0\n\
          s n = refl\n");
      (* Agda tells j n from j m by the domain of j and rewrites by f-any;
         agx leaves the application stuck. *)
      rejects ~options:rewriting
        (rules ^ "t : (n m : ℕ) → f (j n) (j m) ≡ 1\nt n m = refl\n")
        "!=<";
      (* A comparison that waits for a metavariable fires once it is
         solved. Without f-any, which would apply at once. *)
      accepts ~options:rewriting
        (relation
       ^ "postulate\n\
         \  f : ℕ → ℕ → ℕ\n\
         \  f-diag : (x : ℕ) → f x x ≡ 0\n\
          {-# REWRITE f-diag #-}\n\
          both : {n : ℕ} → f n 2 ≡ 0 → n ≡ 2 → ℕ\n\
          both _ _ = 0\n\
          use : ℕ\n\
          use = both refl refl\n");
      let records =
        relation
        ^ "record P : Set where\n\
          \  constructor _,_\n\
          \  field\n\
          \    fst snd : ℕ\n\
           postulate\n\
          \  A : Set\n\
          \  a b : A\n\
          \  pf : P → P → ℕ\n\
          \  pf-any : (x y : P) → pf x y ≡ 1\n\
          \  pf-diag : (x : P) → pf x x ≡ 0\n\
          \  af : A → A → ℕ\n\
          \  af-any : (x y : A) → af x y ≡ 1\n\
          \  af-diag : (x : A) → af x x ≡ 0\n\
           {-# REWRITE pf-any pf-diag af-any af-diag #-}\n"
      in
      (* A record with eta is compared with its projections. *)
      accepts ~options:rewriting
        (records
       ^ "u : (p : P) → pf p (P.fst p , P.snd p) ≡ 0\n\
          u p = refl\n\
          v : (p : P) → pf (P.fst p , P.snd p) p ≡ 0\n\
          v p = refl\n\
          x : af a a ≡ 0\n\
          x = refl\n");
      (* Agda decides these by the variables' types and accepts them. agx
         does not know that distinct values of a record type or of a
         postulated type differ, so it leaves the application stuck rather
         than try the next rule. The last compares a field with a
         projection. *)
      rejects ~options:rewriting
        (records ^ "w : (p q : P) → pf p q ≡ 1\nw p q = refl\n")
        "!=<";
      rejects ~options:rewriting (records ^ "y : af a b ≡ 1\ny = refl\n") "!=<";
      rejects ~options:rewriting
        (records ^ "z : (p : P) → pf p (P.fst p , 0) ≡ 1\nz p = refl\n")
        "!=<";
      (* Distinct constructors, successors of distinct variables, a
         postulate applied to distinct literals, fields of record values, an
         irrelevant field, and a variable whose type is a variable. *)
      accepts ~options:rewriting
        (relation
       ^ "postulate\n\
         \  f : ℕ → ℕ → ℕ\n\
         \  f-any : (x y : ℕ) → f x y ≡ 1\n\
         \  f-diag : (x : ℕ) → f x x ≡ 0\n\
         \  j : ℕ → ℕ\n\
         \  bf : Bool → Bool → ℕ\n\
         \  bf-any : (x y : Bool) → bf x y ≡ 1\n\
         \  bf-diag : (x : Bool) → bf x x ≡ 0\n\
         \  q : (A : Set) → A → A → ℕ\n\
         \  q-diag : (A : Set) (x : A) → q A x x ≡ 0\n\
          {-# REWRITE f-any f-diag bf-any bf-diag q-diag #-}\n\
          a1 : bf true false ≡ 1\n\
          a1 = refl\n\
          a2 : bf true true ≡ 0\n\
          a2 = refl\n\
          a3 : (n m : ℕ) → f (suc n) (suc m) ≡ 1\n\
          a3 n m = refl\n\
          a4 : f (j 2) (j 3) ≡ 1\n\
          a4 = refl\n\
          a5 : q ℕ 2 2 ≡ 0\n\
          a5 = refl\n\
          record P : Set where\n\
         \  constructor _,_\n\
         \  field\n\
         \    fst snd : ℕ\n\
          record R : Set where\n\
         \  constructor r\n\
         \  field\n\
         \    n : ℕ\n\
         \    .e : n ≡ n\n\
          postulate\n\
         \  pf : P → P → ℕ\n\
         \  pf-any : (x y : P) → pf x y ≡ 1\n\
         \  pf-diag : (x : P) → pf x x ≡ 0\n\
         \  rf : R → R → ℕ\n\
         \  rf-diag : (x : R) → rf x x ≡ 0\n\
          {-# REWRITE pf-any pf-diag rf-diag #-}\n\
          a6 : pf (1 , 2) (1 , 3) ≡ 1\n\
          a6 = refl\n\
          a7 : (x : R) → rf x (r (R.n x) refl) ≡ 0\n\
          a7 x = refl\n\
          a8 : (p : P) → f (P.fst p) (P.snd p) ≡ 1\n\
          a8 p = refl\n\
          a9 : (p : P) → f (P.fst p) (P.fst p) ≡ 0\n\
          a9 p = refl\n");
      (* At a type that is a variable, j 2 and j 3 could be equal by eta, so
         agx does not try q-any, which Agda applies. *)
      rejects ~options:rewriting
        (relation
       ^ "postulate\n\
         \  j : ℕ → ℕ\n\
         \  q : (A : Set) → A → A → ℕ\n\
         \  q-any : (A : Set) (x y : A) → q A x y ≡ 1\n\
         \  q-diag : (A : Set) (x : A) → q A x x ≡ 0\n\
          {-# REWRITE q-any q-diag #-}\n\
          c : q ℕ (j 2) (j 3) ≡ 1\n\
          c = refl\n")
        "!=<";
      (* Comparisons below a postulate and against a function stuck on a
         metavariable wait for it. *)
      accepts ~options:rewriting
        (relation
       ^ "postulate\n\
         \  f : ℕ → ℕ → ℕ\n\
         \  f-diag : (x : ℕ) → f x x ≡ 0\n\
         \  j : ℕ → ℕ\n\
          {-# REWRITE f-diag #-}\n\
          g : ℕ → ℕ\n\
          g zero = zero\n\
          g (suc n) = n\n\
          b0 : {n : ℕ} → f (j n) (j 2) ≡ 0 → n ≡ 2 → ℕ\n\
          b0 _ _ = 0\n\
          u0 : ℕ\n\
          u0 = b0 refl refl\n\
          b1 : {n : ℕ} → f (g n) 0 ≡ 0 → n ≡ 0 → ℕ\n\
          b1 _ _ = 0\n\
          u1 : ℕ\n\
          u1 = b1 refl refl\n\
          b2 : {n : ℕ} → f 0 (g n) ≡ 0 → n ≡ 0 → ℕ\n\
          b2 _ _ = 0\n\
          u2 : ℕ\n\
          u2 = b2 refl refl\n"));
  it "should leave out a rule whose head returns other arguments" (fun () ->
      let rules =
        "g : ℕ → ℕ → ℕ\n\
         g zero y = y\n\
         g (suc x) y = suc (g x y)\n\
         postulate r : (x : ℕ) → g zero (g x zero) ≡ x\n\
         {-# REWRITE r #-}\n"
      in
      (* The clause [g zero y = y] turns the left-hand side into [g x zero],
         an application of the same head to other arguments. *)
      fatal_rejects rules
        "[RewriteLHSReduces] r is not a legal rewrite rule, since the \
         left-hand side g zero (g x zero) reduces to g x 0";
      rejects ~options:rewriting
        (relation ^ rules ^ "t : (a : ℕ) → g a zero ≡ a\nt a = refl\n")
        "!=<";
      (* Arguments that only compute are convertible with the written
         ones, so the rule matches their values. *)
      accepts ~options:rewriting
        (relation
       ^ "postulate\n\
         \  f : ℕ → ℕ → ℕ\n\
         \  r : (x : ℕ) → f (0 + 0) x ≡ x\n\
          {-# REWRITE r #-}\n\
          t : (a : ℕ) → f zero a ≡ a\n\
          t a = refl\n"));
  it "should stop a rule that applies its own head as a resource error"
    (fun () ->
      (* Agda accepts this module, since nothing forces [h zero]; agx
         evaluates the argument of [suc] and runs out of depth instead of
         stack. *)
      rejects ~options:rewriting
        (relation
       ^ "postulate\n\
         \  h : ℕ → ℕ\n\
         \  c : ℕ\n\
         \  r : (p : ℕ) → h p ≡ h (h zero)\n\
          {-# REWRITE r #-}\n\
          postulate s : c ≡ suc (h zero)\n")
        "budget exhausted");
  it "should fire a rule once a metavariable it waits for is solved" (fun () ->
      accepts ~options:rewriting
        (relation
       ^ "postulate\n\
         \  f : ℕ → ℕ\n\
         \  f-0 : f zero ≡ 1\n\
          {-# REWRITE f-0 #-}\n\
          both : {n : ℕ} → f n ≡ 1 → n ≡ zero → ℕ\n\
          both _ _ = 0\n\
          use : ℕ\n\
          use = both refl refl\n"));
  it "should see only the rules of imported modules" (fun () ->
      let rules =
        "{-# OPTIONS --rewriting #-}\n\
         module Rules where\n\
         open import Agda.Builtin.Nat\n\
         open import Agda.Builtin.Equality\n\
         open import Agda.Builtin.Equality.Rewrite\n\
         postulate\n\
        \  A : Set\n\
         private postulate A-Nat : A ≡ Nat\n\
         {-# REWRITE A-Nat #-}\n"
      in
      let middle =
        "{-# OPTIONS --rewriting #-}\nmodule Middle where\nimport Rules\n"
      in
      let modules = [ ("Rules", rules); ("Middle", middle) ] in
      accepts ~options:rewriting ~modules
        "import Middle\nopen import Rules using (A)\na : A\na = 0\n";
      (* A module checked after the rules, without importing them, cannot
         use them, though the session has them. *)
      let head =
        "module Head where\n\
         open import Agda.Builtin.Nat\n\
         postulate f : Nat → Nat\n"
      and rule =
        "{-# OPTIONS --rewriting #-}\n\
         module Rule where\n\
         open import Agda.Builtin.Equality\n\
         open import Agda.Builtin.Equality.Rewrite\n\
         open import Head\n\
         postulate f-0 : f 0 ≡ 0\n\
         {-# REWRITE f-0 #-}\n"
      and late =
        "{-# OPTIONS --rewriting #-}\n\
         module Late where\n\
         open import Agda.Builtin.Equality\n\
         open import Head\n\
         test : f 0 ≡ 0\n\
         test = refl\n"
      in
      let modules = [ ("Head", head); ("Rule", rule); ("Late", late) ] in
      accepts ~options:rewriting ~modules
        "import Rule\nopen import Head\ntest : f 0 ≡ 0\ntest = refl\n";
      rejects ~options:rewriting ~modules "import Rule\nimport Late\n" "!=<";
      rejects ~modules:[ ("Rules", rules) ] "import Rules\n" "[InfectiveImport]");
  it "should check the rewrite relation" (fun () ->
      rejects "postulate R : ℕ → ℕ → Set\n{-# BUILTIN REWRITE R #-}\n"
        "[NeedOptionRewriting] Option --rewriting needed";
      accepts ~options:rewriting
        "postulate\n\
        \  _~_ : {A : Set} → A → A → Set\n\
        \  f : ℕ → ℕ\n\
        \  f-id : (n : ℕ) → f n ~ n\n\
         {-# BUILTIN REWRITE _~_ #-}\n\
         {-# REWRITE f-id #-}\n\
         three : f 3 ≡ 3\n\
         three = refl\n";
      rejects ~options:rewriting
        "postulate R : {A : Set} {x y : A} → Set\n{-# BUILTIN REWRITE R #-}\n"
        "because its two final arguments are not both visible.";
      rejects ~options:rewriting
        "postulate R : ℕ → Set\n{-# BUILTIN REWRITE R #-}\n"
        "because it should accept at least two arguments";
      rejects ~options:rewriting
        "postulate R : ℕ → ℕ → ℕ\n{-# BUILTIN REWRITE R #-}\n"
        "because its type does not end in a sort, but in Nat";
      rejects ~options:rewriting "{-# BUILTIN REWRITE R #-}\n" "not in scope: R";
      rejects ~options:rewriting "{-# BUILTIN REWRITE zero #-}\n"
        "unsupported: a rewrite relation that is not a definition");
  it "should report illegal rules as Agda does" (fun () ->
      let illegal body fragment =
        fatal_rejects body fragment;
        (* Without --warning=error the rule is only left out. *)
        accepts ~options:rewriting (relation ^ body)
      in
      illegal
        "postulate\n\
        \  f : ℕ → ℕ\n\
        \  any : (m n : ℕ) → f m ≡ n\n\
         {-# REWRITE any #-}\n"
        "[RewriteVariablesNotBoundByLHS] any is not a legal rewrite rule, \
         since the following variables are not bound by the left hand side: n";
      illegal
        "postulate\n\
        \  f : ℕ → ℕ\n\
        \  ignore : (m n : ℕ) → f m ≡ m\n\
         {-# REWRITE ignore #-}\n"
        "following variables are not bound by the left hand side: n";
      illegal
        "zero+ : (n : ℕ) → zero + n ≡ n\n\
         zero+ n = refl\n\
         {-# REWRITE zero+ #-}\n"
        "[RewriteLHSReduces] zero+ is not a legal rewrite rule, since the \
         left-hand side zero + n reduces to n";
      illegal
        "postulate everything : (n : ℕ) → n ≡ zero\n\
         {-# REWRITE everything #-}\n"
        "[RewriteLHSNotDefinitionOrConstructor]";
      illegal "postulate p : ℕ\n{-# REWRITE p #-}\n"
        "[RewriteDoesNotTargetRewriteRelation] p does not target rewrite \
         relation";
      illegal "postulate p : List ℕ ≡ List ℕ\n{-# REWRITE p #-}\n"
        "[RewriteHeadSymbolIsTypeConstructor] p is not a legal rewrite rule, \
         since the head symbol List is a type constructor.";
      illegal
        "postulate\n\
        \  f : ℕ → ℕ\n\
        \  f-0 : f 0 ≡ 0\n\
         {-# REWRITE f-0 #-}\n\
         {-# REWRITE f-0 #-}\n"
        "[DuplicateRewriteRule] Rewrite rule f-0 has already been added";
      illegal "{-# REWRITE #-}\n" "[EmptyRewritePragma] Empty REWRITE pragma";
      illegal "{-# REWRITE missing #-}\n" "[NotInScope] Not in scope: missing";
      (* A pattern synonym is no rule either; [pattern] itself is a mark
         that --warning=error refuses. *)
      accepts ~options:rewriting
        (relation ^ "pattern one = suc zero\n{-# REWRITE one #-}\n");
      illegal "f : ℕ → ℕ\nf n = n\n  where\n  {-# REWRITE n #-}\n"
        "[NotARewriteRule] n is not a legal rewrite rule";
      fatal_rejects
        "postulate f : ℕ → ℕ\n\
         later : (n : ℕ) → f n ≡ n\n\
         {-# REWRITE later #-}\n\
         later n = later n\n"
        "[RewriteBeforeFunctionDefinition] Rewrite rule from function later \
         cannot be added before the function definition";
      rejects "postulate\n  f : ℕ → ℕ\n  f-0 : f 0 ≡ 0\n{-# REWRITE f-0 #-}\n"
        "[NeedOptionRewriting]");
  (* [Legal] in rewriting.agda asks both sides to have the head's sort and
     every variable to occur on the left; under it a step keeps sorts
     ([preserve]). Each module below is one case of [Conditions] or
     [NonLinear] there, and pinned Agda 2.8.0 gives the verdicts asserted. *)
  it "should rewrite only by rules that Legal admits" (fun () ->
      (* A legal rule fires, below a symbol too. *)
      accepts ~options:rewriting
        (relation
       ^ "postulate\n\
         \  A : Set\n\
         \  k : A → A\n\
         \  k-id : (x : A) → k x ≡ x\n\
          {-# REWRITE k-id #-}\n\
          use : (x : A) → k (k x) ≡ x\n\
          use x = refl\n");
      (* [unbound-result-untyped]: y does not occur on the left, so the rule
         is left out and k x does not become g y. *)
      rejects ~options:rewriting
        (relation
       ^ "postulate\n\
         \  A B : Set\n\
         \  k : A → A\n\
         \  g : B → A\n\
         \  unbound : (x : A) (y : B) → k x ≡ g y\n\
          {-# REWRITE unbound #-}\n\
          use : (x : A) (y : B) → k x ≡ g y\n\
          use x y = refl\n")
        "k x ≡ k x !=< k x ≡ g y";
      (* [variable-result-untyped]: a variable left-hand side has no head
         symbol, so the rule is left out. *)
      rejects ~options:rewriting
        (relation
       ^ "postulate\n\
         \  A : Set\n\
         \  c : A\n\
         \  everything : (x : A) → x ≡ c\n\
          {-# REWRITE everything #-}\n\
          use : (x : A) → x ≡ c\n\
          use x = refl\n")
        "x ≡ x !=< x ≡ c";
      (* [not-an-instance]: matching p x x by union would rewrite p c (k c).
         Agda compares the two bindings and leaves that term alone, as agx
         does. *)
      let diagonal =
        relation
        ^ "postulate\n\
          \  A : Set\n\
          \  c : A\n\
          \  k : A → A\n\
          \  p : A → A → A\n\
          \  diagonal : (x : A) → p x x ≡ x\n\
           {-# REWRITE diagonal #-}\n"
      in
      accepts ~options:rewriting (diagonal ^ "use : p c c ≡ c\nuse = refl\n");
      rejects ~options:rewriting
        (diagonal ^ "use : p c (k c) ≡ c\nuse = refl\n")
        "p c (k c) ≡ p c (k c) !=< p c (k c) ≡ c");
  (* Pinned Agda 2.8.0 gives each verdict below. A variable that occurs on
     the right only below a binder is still unbound, so its rule is left out
     and the equation stays unproved. *)
  it "should find the right-hand side's variables below its binders" (fun () ->
      let unbound sides =
        let body =
          "postulate\n  f : ℕ → ℕ → ℕ\n  F : ℕ → Set\n  bad : (m n : ℕ) → "
          ^ sides ^ "\n{-# REWRITE bad #-}\n"
        in
        fatal_rejects body
          "[RewriteVariablesNotBoundByLHS] bad is not a legal rewrite rule, \
           since the following variables are not bound by the left hand side: \
           n";
        rejects ~options:rewriting
          (relation ^ body ^ "use : (m n : ℕ) → " ^ sides ^ "\nuse m n = refl\n")
          "!=<"
      in
      unbound "f m ≡ (λ k → n)";
      unbound "F m ≡ (ℕ → F n)";
      unbound "F m ≡ (F n → ℕ)";
      (* The variables bound on the left may occur below binders. *)
      accepts ~options:rewriting
        (relation
       ^ "postulate\n\
         \  f : ℕ → ℕ → ℕ\n\
         \  F : ℕ → Set\n\
         \  shift : (m : ℕ) → f m ≡ (λ k → k + m)\n\
         \  spread : (m : ℕ) → F (suc m) ≡ ((k : ℕ) → F (k + m))\n\
          {-# REWRITE shift spread #-}\n\
          five : f 2 3 ≡ 5\n\
          five = refl\n\
          apply : ((k : ℕ) → F (k + 2)) → F 3\n\
          apply h = h\n"));
  (* A module parameter is a variable of the rule. A head declared in the
     module takes it as an argument, so the left-hand side binds it; a head
     declared outside does not. Pinned Agda 2.8.0 agrees. *)
  it "should treat module parameters as variables of a rule" (fun () ->
      accepts ~options:rewriting
        (relation
       ^ "module M (k : ℕ) where\n\
         \  postulate\n\
         \    f : ℕ → ℕ\n\
         \    r : (n : ℕ) → f n ≡ k\n\
         \  {-# REWRITE r #-}\n\
         \  use : f 3 ≡ k\n\
         \  use = refl\n");
      fatal_rejects
        "postulate\n\
        \  f : ℕ → ℕ\n\
         module M (k : ℕ) where\n\
        \  postulate\n\
        \    r : (n : ℕ) → f n ≡ k\n\
        \  {-# REWRITE r #-}\n"
        "[RewriteVariablesNotBoundByLHS] r is not a legal rewrite rule, since \
         the following variables are not bound by the left hand side: k");
  (* An omitted argument of the rule is a solved metavariable, which the
     left-hand side matches as written: [g] at another type is left alone. *)
  it "should match the solved implicit arguments of a rule" (fun () ->
      let rule =
        relation
        ^ "postulate\n\
          \  g : {A : Set} → A → A\n\
          \  g-suc : (x : ℕ) → g x ≡ suc x\n\
           {-# REWRITE g-suc #-}\n\
           four : g 3 ≡ 4\n\
           four = refl\n"
      in
      accepts ~options:rewriting rule;
      rejects ~options:rewriting
        (rule ^ "same : g true ≡ true\nsame = refl\n")
        "g Bool true ≡ g Bool true !=< g Bool true ≡ true";
      accepts ~options:rewriting
        (relation
       ^ "postulate\n\
         \  g : {A : Set} → A → A\n\
         \  g-id : {A : Set} (x : A) → g x ≡ x\n\
          {-# REWRITE g-id #-}\n\
          three : g 3 ≡ 3\n\
          three = refl\n\
          same : g true ≡ true\n\
          same = refl\n"));
  it "should refuse rules outside the fragment it decides" (fun () ->
      let refused ?(options = rewriting) body fragment =
        rejects ~options (relation ^ body) ("unsupported: " ^ fragment)
      in
      refused "postulate s : (n : ℕ) → suc n ≡ n\n{-# REWRITE s #-}\n"
        "a rewrite rule for a constructor";
      refused "postulate s : zero ≡ 1\n{-# REWRITE s #-}\n"
        "a rewrite rule for a constructor";
      refused
        "postulate\n  f : (ℕ → ℕ) → ℕ\n  f-s : f suc ≡ 0\n{-# REWRITE f-s #-}\n"
        "a rewrite rule that matches a function";
      refused
        "record P : Set where\n\
        \  field fst : ℕ\n\
         postulate\n\
        \  g : ℕ → P\n\
        \  f : P → ℕ\n\
        \  f-g : (n : ℕ) → f (g n) ≡ n\n\
         {-# REWRITE f-g #-}\n"
        "a rewrite rule that matches a record with eta by its projections";
      refused "postulate\n  f : .ℕ → ℕ\n  f-0 : f 0 ≡ 0\n{-# REWRITE f-0 #-}\n"
        "a rewrite rule that matches an irrelevant argument";
      refused
        "postulate\n\
        \  f : ℕ → ℕ\n\
        \  f-v : (g : ℕ → ℕ) → f (g 0) ≡ 0\n\
         {-# REWRITE f-v #-}\n"
        "a rewrite rule with this left-hand side pattern";
      refused ~options:"{-# OPTIONS --rewriting --prop #-}\n"
        "postulate f-0 : 0 ≡ 0\n{-# REWRITE f-0 #-}\n"
        "rewrite rules with --prop enabled";
      refused
        "id : ℕ → ℕ\n\
         id n = n\n\
         {-# INLINE id #-}\n\
         postulate i : (n : ℕ) → id n ≡ n\n\
         {-# REWRITE i #-}\n"
        "a rewrite rule whose head is inlined";
      refused
        "data D (n : ℕ) : Set where\n\
        \  d : D n\n\
         get : (n : ℕ) → D n → ℕ\n\
         get n d = n\n\
         postulate g : (n : ℕ) (x : D n) → get n x ≡ 0\n\
         {-# REWRITE g #-}\n"
        "a rewrite rule whose head may be projection-like";
      let unprojected marks =
        relation
        ^ "data D (n : ℕ) : Set where\n\
          \  d : D n\n\
           get : (n : ℕ) → D n → ℕ\n\
           get n d = n\n" ^ marks
        ^ "postulate g : (n : ℕ) (x : D n) → get n x ≡ 0\n\
           {-# REWRITE g #-}\n\
           zero' : (n : ℕ) (x : D n) → get n x ≡ 0\n\
           zero' n x = refl\n"
      in
      accepts ~options:rewriting
        (unprojected "{-# NOT_PROJECTION_LIKE get #-}\n");
      accepts ~options:"{-# OPTIONS --rewriting --no-projection-like #-}\n"
        (unprojected "");
      refused
        "postulate\n\
        \  f : ℕ → ℕ\n\
        \  ax : (m : ℕ) → f m ≡ m\n\
         unused : (m n : ℕ) → f m ≡ m\n\
         unused m n = ax m\n\
         {-# REWRITE unused #-}\n"
        "a rewrite rule from a function with unused arguments";
      refused
        "postulate\n\
        \  f : ℕ → ℕ\n\
        \  f-0 : f 0 ≡ 0\n\
         data D : Set\n\
         {-# REWRITE f-0 #-}\n\
         data D where\n"
        "a rewrite rule while a definition is pending";
      refused
        "Id : ℕ → ℕ → Set\n\
         Id = _≡_\n\
         postulate\n\
        \  f : ℕ → ℕ\n\
        \  p : (n : ℕ) → Id (f n) n\n\
         {-# REWRITE p #-}\n"
        "a rewrite rule whose relation is computed")
