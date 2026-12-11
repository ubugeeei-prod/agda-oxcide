let describe = Test.describe

open Source_cases

let () =
  describe "metaprograms" @@ fun it ->
  let header =
    String.concat "\n"
      [
        "open import Agda.Builtin.Unit";
        "open import Agda.Builtin.Reflection";
        "open import Agda.Builtin.String";
        "vArg : {A : Set} → A → Arg A";
        "vArg = arg (arg-info visible (modality relevant quantity-ω))";
        "";
      ]
  in
  let run tactic = header ^ "x : ℕ\nx = unquote (λ h → " ^ tactic ^ ")\n" in
  it "should run tactics as pinned Agda does" (fun () ->
      (* Agda 2.8.0 accepts the same file. *)
      accepts ~bare:true
        {|
module test where
open import Agda.Builtin.Equality
open import Agda.Builtin.List
open import Agda.Builtin.Nat
open import Agda.Builtin.Maybe
open import Agda.Builtin.Unit
open import Agda.Builtin.Reflection

vArg : {A : Set} → A → Arg A
vArg = arg (arg-info visible (modality relevant quantity-ω))

id : {A : Set} → A → A
id x = x

u1 : Nat
u1 = unquote (λ h → unify h (def (quote id) (vArg (lit (nat 1)) ∷ [])))
u1-ok : u1 ≡ 1
u1-ok = refl
u2 : Maybe Nat
u2 = unquote (λ h → unify h (con (quote just) (vArg (lit (nat 1)) ∷ [])))
u2-ok : u2 ≡ just 1
u2-ok = refl
u3 : Nat → Nat
u3 = unquote (λ h → unify h (lam visible (abs "x" (con (quote suc) (vArg (var 0 []) ∷ [])))))
u3-ok : u3 2 ≡ 3
u3-ok = refl
u4 : Set
u4 = unquote (λ h → unify h (pi (vArg (def (quote Nat) [])) (abs "_" (def (quote Nat) []))))
u4-ok : u4 ≡ (Nat → Nat)
u4-ok = refl
u5 : Nat
u5 = unquote (λ h → catchTC (bindTC (unify h (lit (nat 1))) (λ _ → typeError [])) (unify h (lit (nat 2))))
u5-ok : u5 ≡ 2
u5-ok = refl
u6 : Set₁
u6 = unquote (λ h → unify h (agda-sort (lit 0)))
u6-ok : u6 ≡ Set
u6-ok = refl
u7 : {A : Set} → A → A
u7 = unquote (λ h → unify h (lam visible (abs "x" (var 0 []))))
u8 : Nat
u8 = unquote (λ h → bindTC (returnTC 4) (λ n → unify h (lit (nat n))))
u8-ok : u8 ≡ 4
u8-ok = refl
|});
  it "should check the terms that a tactic unifies" (fun () ->
      rejects (run "unify h (lit (string \"three\"))") "!=<";
      rejects (run "unify h unknown") "unsolved";
      rejects (run "returnTC tt") "unsolved";
      rejects (run "unify h (var 0 [])") "a reflected variable is out of scope";
      rejects
        (run "unify h (def (quote zero) [])")
        "def applied to a constructor";
      rejects
        (run "unify h (con (quote ℕ) [])")
        "con applied to a name that is no constructor";
      rejects (run "unify (lit (nat 1)) (lit (nat 2))") "1 != 2");
  it "should unquote each form of term" (fun () ->
      accepts
        (header
       ^ {|open import Agda.Builtin.Char
open import Agda.Builtin.Word
open import Agda.Primitive
appHidden : ({n : ℕ} → ℕ) → ℕ
appHidden f = f {1}
hiddenArgument : ℕ
hiddenArgument = unquote (λ h → unify h (def (quote appHidden) (vArg (lam hidden (abs "n" (var 0 []))) ∷ [])))
appInstance : ({{n : ℕ}} → ℕ) → ℕ
appInstance f = f {{2}}
instanceArgument : ℕ
instanceArgument = unquote (λ h → unify h (def (quote appInstance) (vArg (lam instance′ (abs "n" (var 0 []))) ∷ [])))
instance-ok : instanceArgument ≡ 2
instance-ok = refl
app : ({A : Set} → A → A) → ℕ
app f = f 1
inserted : ℕ
inserted = unquote (λ h → unify h (def (quote app) (vArg (lam visible (abs "x" (var 0 []))) ∷ [])))
inserted-ok : inserted ≡ 1
inserted-ok = refl
setTerm : Set₁
setTerm = unquote (λ h → unify h (agda-sort (set (def (quote lzero) []))))
set-ok : setTerm ≡ Set
set-ok = refl
set₁ : Set₂
set₁ = unquote (λ h → unify h (agda-sort (lit 1)))
set₁-ok : set₁ ≡ Set₁
set₁-ok = refl
character : Char
character = unquote (λ h → unify h (lit (char 'a')))
character-ok : character ≡ 'a'
character-ok = refl
named : Name
named = unquote (λ h → unify h (lit (name (quote ℕ))))
named-ok : named ≡ quote ℕ
named-ok = refl
first : ℕ
first = unquote (λ h → catchTC (unify h (lit (nat 1))) (unify h (lit (nat 2))))
first-ok : first ≡ 1
first-ok = refl
|}
        ));
  it "should reject reflected values that are not canonical" (fun () ->
      List.iter
        (fun (declaration, tactic, message) ->
          rejects
            (header
           ^ "open import Agda.Builtin.Float\nopen import Agda.Builtin.Word\n"
           ^ declaration ^ "\nx : ℕ\nx = unquote (λ h → " ^ tactic ^ ")\n")
            message)
        [
          ("postulate t : Term", "unify h t", "non-canonical term");
          ( "postulate ps : List (Arg Term)",
            "unify h (def (quote _+_) ps)",
            "non-canonical list" );
          ( "postulate n : ℕ",
            "unify h (var n [])",
            "non-canonical natural number" );
          ("postulate f : Name", "unify h (def f [])", "non-canonical name");
          ( "postulate v : Visibility",
            "unify h (lam v (abs \"x\" unknown))",
            "non-canonical visibility" );
          ( "postulate m : Modality",
            "unify h (def (quote _+_) (arg (arg-info visible m) unknown ∷ []))",
            "non-canonical modality" );
          ( "postulate i : ArgInfo",
            "unify h (def (quote _+_) (arg i unknown ∷ []))",
            "non-canonical argument information" );
          ( "postulate a : Arg Term",
            "unify h (def (quote _+_) (a ∷ []))",
            "non-canonical argument" );
          ( "postulate a : Arg Term",
            "unify h (pi a (abs \"x\" unknown))",
            "non-canonical function type" );
          ( "postulate s : String",
            "unify h (pi (vArg unknown) (abs s unknown))",
            "non-canonical string" );
          ("postulate l : Literal", "unify h (lit l)", "non-canonical literal");
          ( "",
            "unify h (lit (word64 (primWord64FromNat 3)))",
            "unsupported: unquoting this literal" );
          ( "postulate f : Float",
            "unify h (lit (float f))",
            "unsupported: unquoting this literal" );
          ( "postulate p : ErrorPart",
            "typeError (p ∷ [])",
            "non-canonical error part" );
          ("", "unify h (agda-sort (lit 2000000))", "");
        ];
      rejects
        (header
       ^ "module _ (m : TC ⊤) where\n  x : ℕ\n  x = unquote (λ h → m)\n")
        "non-canonical type checking computation");
  it "should report failures and refuse what it cannot run" (fun () ->
      rejects
        (run
           "typeError (strErr \"no \" ∷ nameErr (quote ℕ) ∷ termErr (lit (nat \
            1)) ∷ [])")
        "no Nat";
      rejects
        (header ^ "postulate m : TC ⊤\nx : ℕ\nx = unquote (λ h → m)\n")
        "Cannot unquote non-canonical type checking computation";
      rejects
        (run "bindTC getContext (λ _ → returnTC tt)")
        "unsupported: the TC operation getContext";
      rejects
        (run
           "unify h (def (quote _+_) (arg (arg-info visible (modality \
            irrelevant quantity-ω)) (lit (nat 1)) ∷ []))")
        "unsupported: unquoting an irrelevant or erased argument";
      rejects
        (run "unify h (lam visible (abs \"x\" (var 0 [])))")
        "unsupported: unquoting a lambda without its function type";
      rejects
        (run "unify h (pat-lam [] [])")
        "unsupported: unquoting a pattern-matching lambda";
      rejects
        (header
       ^ "bad : Term → TC ⊤\n\
          bad (meta m _) = unify (meta m (vArg unknown ∷ [])) (lit (nat 1))\n\
          bad _ = returnTC tt\n\
          x : ℕ\n\
          x = unquote bad\n")
        "unsupported: unquoting a metavariable other than the hole";
      rejects
        (run "unify h (agda-sort unknown)")
        "unsupported: unquoting this sort";
      rejects "x : ℕ\nx = unquote zero\n" "builtin (Agda.Builtin.Reflection)";
      (* A failure that is a refusal is not caught. *)
      rejects
        (run
           "catchTC (bindTC getContext (λ _ → returnTC tt)) (unify h (lit (nat \
            1)))")
        "unsupported: the TC operation getContext");
  it "should check termination through the terms that tactics build" (fun () ->
      (* Pinned Agda 2.8.0 gives each of these verdicts: the termination
         checker sees the term that the tactic unified with the hole. *)
      let call name argument =
        "unify h (def (quote " ^ name ^ ") " ^ argument ^ ")"
      in
      accepts
        (header
       ^ "count : ℕ → ℕ\ncount zero = zero\ncount (suc n) = unquote (λ h → "
        ^ call "count" "(vArg (var 0 []) ∷ [])"
        ^ ")\n");
      let loops body = rejects (header ^ body) "termination checking failed" in
      loops ("loop : ⊥\nloop = unquote (λ h → " ^ call "loop" "[]" ^ ")\n");
      loops
        ("f : ℕ → ⊥\nf n = unquote (λ h → "
        ^ call "f" "(vArg (var 0 []) ∷ [])"
        ^ ")\n");
      loops
        ("ping : ⊥\npong : ⊥\nping = pong\npong = unquote (λ h → "
       ^ call "ping" "[]" ^ ")\n");
      (* The call may come from a handler or a continuation. *)
      loops
        ("loop : ⊥\nloop = unquote (λ h → catchTC (typeError []) ("
       ^ call "loop" "[]" ^ "))\n");
      loops
        "loop : ⊥\n\
         loop = unquote (λ h → bindTC (returnTC (def (quote loop) [])) (λ t → \
         unify h t))\n";
      (* A growing argument under a reflected lambda. *)
      loops
        "g : ℕ → ⊥\n\
         g = unquote (λ h → unify h (lam visible (abs \"n\" (def (quote g) \
         (vArg (con (quote suc) (vArg (var 0 []) ∷ [])) ∷ [])))))\n");
  it "should quote what it unquotes as pinned Agda does" (fun () ->
      (* Record 0538: quote after unquote is the identity on reflected
         terms. Pinned Agda 2.8.0 accepts this module. Each reflected term
         is unquoted under binders and quoted back, including the
         eta-contracted reflection of a successor function. *)
      accepts ~bare:true
        {|
module test where
open import Agda.Builtin.Reflection
open import Agda.Builtin.Equality
open import Agda.Builtin.Nat
open import Agda.Builtin.List
open import Agda.Builtin.Unit

give : Term → Term → TC ⊤
give t hole = unify hole t

vArg : {A : Set} → A → Arg A
vArg = arg (arg-info visible (modality relevant quantity-ω))

_ : quoteTerm (λ (n : Nat) → suc n) ≡ con (quote suc) []
_ = refl

_ : quoteTerm (λ (n : Nat) → unquote (give (var 0 [])) + 1)
    ≡ quoteTerm (λ (n : Nat) → n + 1)
_ = refl

_ : quoteTerm (λ (f : Nat → Nat) (n : Nat) →
      unquote (give (var 1 (vArg (var 0 []) ∷ []))))
    ≡ quoteTerm (λ (f : Nat → Nat) (n : Nat) → f n)
_ = refl

_ : quoteTerm (λ (n : Nat) → unquote (give (def (quote _+_)
      (vArg (var 0 []) ∷ vArg (lit (nat 7)) ∷ []))))
    ≡ quoteTerm (λ (n : Nat) → n + 7)
_ = refl

_ : quoteTerm (unquote (give (quoteTerm 7))) ≡ lit (nat 7)
_ = refl
|})
