{-# OPTIONS --safe --without-K #-}

module lower where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Nat using (Nat; zero; suc; _+_; _*_; _-_; _<_; mod-helper)

data Type : Set where
  boolean natural other : Type

data Value : Set where
  bool : Bool → Value
  nat : Nat → Value

data Program : Set where
  lowered-bool : Bool → Program
  lowered-nat : Nat → Program

select : Type → Bool → Nat → Maybe Program
select boolean b n = just (lowered-bool b)
select natural b n = just (lowered-nat n)
select other b n = nothing

execute : Program → Value
execute (lowered-bool b) = bool b
execute (lowered-nat n) = nat n

unsupported : (b : Bool) (n : Nat) → select other b n ≡ nothing
unsupported b n = refl

boolean-result : (b : Bool) → execute (lowered-bool b) ≡ bool b
boolean-result b = refl

natural-result : (n : Nat) → execute (lowered-nat n) ≡ nat n
natural-result n = refl

------------------------------------------------------------------------
-- The lowered code computes the evaluator's value

-- Both lowerings emit straight-line SSA values into Cranelift blocks: I64
-- constants, additions, subtractions, and multiplications, and for each
-- Boolean split a conditional branch to two blocks whose results jump
-- forward to a join block with one parameter. Code below models that IR. A
-- value is named by its definition order (its level); `out` leaves a
-- region with a value, as `return` leaves the function and a jump carries
-- a branch's result to the join. A join sees the values defined before its
-- branch and its parameter, not the values defined inside the branches:
-- Cranelift's dominance rule. The machine word has `suc top` values, and
-- addition and multiplication wrap.

infixr 5 _++_

_++_ : ∀ {A : Set} → List A → List A → List A
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

_∷ʳ_ : ∀ {A : Set} → List A → A → List A
xs ∷ʳ x = xs ++ (x ∷ [])

length : ∀ {A : Set} → List A → Nat
length [] = zero
length (_ ∷ xs) = suc (length xs)

lookup : List Nat → Nat → Maybe Nat
lookup [] i = nothing
lookup (x ∷ xs) zero = just x
lookup (x ∷ xs) (suc i) = lookup xs i

cong : ∀ {A B : Set} (f : A → B) {x y} → x ≡ y → f x ≡ f y
cong f refl = refl

sym : ∀ {A : Set} {x y : A} → x ≡ y → y ≡ x
sym refl = refl

trans : ∀ {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl q = q

data Op : Set where
  add sub mul : Op

data Code : Set where
  out : Nat → Code
  iconst : Nat → Code → Code
  binop : Op → Nat → Nat → Code → Code
  diamond : (condition : Nat) (yes no rest : Code) → Code

-- The first list extends to the second.
data Prefix : List Nat → List Nat → Set where
  stop : ∀ {ys} → Prefix [] ys
  keep : ∀ {x xs ys} → Prefix xs ys → Prefix (x ∷ xs) (x ∷ ys)

prefix-refl : ∀ xs → Prefix xs xs
prefix-refl [] = stop
prefix-refl (x ∷ xs) = keep (prefix-refl xs)

prefix-trans : ∀ {xs ys zs} → Prefix xs ys → Prefix ys zs → Prefix xs zs
prefix-trans stop q = stop
prefix-trans (keep p) (keep q) = keep (prefix-trans p q)

prefix-snoc : ∀ xs x → Prefix xs (xs ∷ʳ x)
prefix-snoc [] x = stop
prefix-snoc (y ∷ xs) x = keep (prefix-snoc xs x)

lookup-prefix : ∀ {xs ys} i {v} → Prefix xs ys → lookup xs i ≡ just v →
  lookup ys i ≡ just v
lookup-prefix zero (keep p) found = found
lookup-prefix (suc i) (keep p) found = lookup-prefix i p found

lookup-snoc : ∀ xs x → lookup (xs ∷ʳ x) (length xs) ≡ just x
lookup-snoc [] x = refl
lookup-snoc (y ∷ xs) x = lookup-snoc xs x

length-snoc : ∀ {A : Set} (xs : List A) x → length (xs ∷ʳ x) ≡ suc (length xs)
length-snoc [] x = refl
length-snoc (y ∷ xs) x = cong suc (length-snoc xs x)

_≤ᵇ_ : Nat → Nat → Bool
zero ≤ᵇ n = true
suc m ≤ᵇ zero = false
suc m ≤ᵇ suc n = m ≤ᵇ n

infix 0 if_then_else_

if_then_else_ : ∀ {A : Set} → Bool → A → A → A
if true then x else y = x
if false then x else y = y

module Machine (top : Nat) where

  wrap : Nat → Nat
  wrap n = mod-helper 0 top n top

  -- Two's complement subtraction of two words.
  machine : Op → Nat → Nat → Nat
  machine add x y = wrap (x + y)
  machine mul x y = wrap (x * y)
  machine sub x y = if y ≤ᵇ x then x - y else (x + suc top) - y

  mutual
    exec : List Nat → Code → Maybe Nat
    exec env (out r) = lookup env r
    exec env (iconst n rest) = exec (env ∷ʳ n) rest
    exec env (binop op a b rest) = operands env op (lookup env a) (lookup env b) rest
    exec env (diamond c yes no rest) = branch env (lookup env c) yes no rest

    operands : List Nat → Op → Maybe Nat → Maybe Nat → Code → Maybe Nat
    operands env op (just x) (just y) rest = exec (env ∷ʳ machine op x y) rest
    operands env op _ _ rest = nothing

    branch : List Nat → Maybe Nat → (yes no rest : Code) → Maybe Nat
    branch env nothing yes no rest = nothing
    branch env (just zero) yes no rest = join env (exec env no) rest
    branch env (just (suc _)) yes no rest = join env (exec env yes) rest

    join : List Nat → Maybe Nat → Code → Maybe Nat
    join env nothing rest = nothing
    join env (just v) rest = exec (env ∷ʳ v) rest

  -- A word below the modulus is its own residue.
  +-suc : ∀ m n → m + suc n ≡ suc (m + n)
  +-suc zero n = refl
  +-suc (suc m) n = cong suc (+-suc m n)

  infix 4 _≤_

  data _≤_ : Nat → Nat → Set where
    z≤n : ∀ {n} → zero ≤ n
    s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n

  residue : ∀ acc n j → n ≤ j → mod-helper acc top n j ≡ acc + n
  residue acc zero j z≤n = sym (+-zero acc)
    where
    +-zero : ∀ m → m + zero ≡ m
    +-zero zero = refl
    +-zero (suc m) = cong suc (+-zero m)
  residue acc (suc n) (suc j) (s≤s small) =
    trans (residue (suc acc) n j small) (sym (+-suc acc n))

  wrap-small : ∀ n → n ≤ top → wrap n ≡ n
  wrap-small n small = residue 0 n top small

  -- Running code from a machine environment reaches the continuation in a
  -- larger environment where the value is defined.
  record Ran (env : List Nat) (k : Nat → Nat → Code) (code : Code)
    (v : Nat) : Set where
    constructor ran
    field
      final : List Nat
      grows : Prefix env final
      level : Nat
      found : lookup final level ≡ just v
      runs : exec env code ≡ exec final (k (length final) level)

  -- Running more code first, in a larger environment.
  after : ∀ {env env′ k code code′ v} → Prefix env env′ →
    exec env code ≡ exec env′ code′ → Ran env′ k code′ v → Ran env k code v
  after grows runs (ran final grows′ level found runs′) =
    ran final (prefix-trans grows grows′) level found (trans runs runs′)

  -- A value defined at the end of the environment, named as the compiler
  -- names it: by the environment's length before it.
  fresh : ∀ env v (k : Nat → Nat → Code) n code → n ≡ length env →
    exec env code ≡ exec (env ∷ʳ v) (k (suc n) n) → Ran env k code v
  fresh env v k n code refl runs =
    ran (env ∷ʳ v) (prefix-snoc env v) (length env) (lookup-snoc env v)
      (trans runs (cong (λ m → exec (env ∷ʳ v) (k m (length env)))
        (sym (length-snoc env v))))

  binop-runs : ∀ env op a b rest x y → lookup env a ≡ just x →
    lookup env b ≡ just y →
    exec env (binop op a b rest) ≡ exec (env ∷ʳ machine op x y) rest
  binop-runs env op a b rest x y left right rewrite left | right = refl

  -- Lowering two operands in turn, then combining them.
  binary : ∀ env k vx vy v (ex ey : Nat → (Nat → Nat → Code) → Code)
    (finish : Nat → Nat → Nat → Code) →
    (∀ env′ k′ → Ran env′ k′ (ex (length env′) k′) vx) →
    (∀ env′ k′ → Ran env′ k′ (ey (length env′) k′) vy) →
    (∀ env′ r₁ r₂ → lookup env′ r₁ ≡ just vx → lookup env′ r₂ ≡ just vy →
      Ran env′ k (finish r₁ r₂ (length env′)) v) →
    Ran env k
      (ex (length env) (λ n₁ r₁ → ey n₁ (λ n₂ r₂ → finish r₁ r₂ n₂))) v
  binary env k vx vy v ex ey finish left right last =
    first (left env (λ n₁ r₁ → ey n₁ (λ n₂ r₂ → finish r₁ r₂ n₂)))
    where
    first : Ran env (λ n₁ r₁ → ey n₁ (λ n₂ r₂ → finish r₁ r₂ n₂))
        (ex (length env) (λ n₁ r₁ → ey n₁ (λ n₂ r₂ → finish r₁ r₂ n₂))) vx →
      Ran env k
        (ex (length env) (λ n₁ r₁ → ey n₁ (λ n₂ r₂ → finish r₁ r₂ n₂))) v
    first (ran env₁ grows₁ r₁ found₁ runs₁) =
      after grows₁ runs₁ (second (right env₁ (λ n₂ r₂ → finish r₁ r₂ n₂)))
      where
      second : Ran env₁ (λ n₂ r₂ → finish r₁ r₂ n₂)
          (ey (length env₁) (λ n₂ r₂ → finish r₁ r₂ n₂)) vy →
        Ran env₁ k (ey (length env₁) (λ n₂ r₂ → finish r₁ r₂ n₂)) v
      second (ran env₂ grows₂ r₂ found₂ runs₂) =
        after grows₂ runs₂
          (last env₂ r₁ r₂ (lookup-prefix r₁ grows₂ found₁) found₂)

  ----------------------------------------------------------------------
  -- Natural numbers

  -- `Lower_nat` keeps beside each SSA value its exact magnitude, which for
  -- these closed terms is the evaluator's value. It refuses a magnitude
  -- above its bound, emits a successor as an addition of one, and emits a
  -- subtraction only when the left magnitude is at least the right one,
  -- and a zero constant otherwise.
  data NatExpr : Set where
    literal : Nat → NatExpr
    successor : NatExpr → NatExpr
    plus minus times : NatExpr → NatExpr → NatExpr

  evaluate : NatExpr → Nat
  evaluate (literal n) = n
  evaluate (successor e) = suc (evaluate e)
  evaluate (plus x y) = evaluate x + evaluate y
  evaluate (minus x y) = evaluate x - evaluate y
  evaluate (times x y) = evaluate x * evaluate y

  -- Every sum and product the lowering emits fits the bound.
  data Accepted (bound : Nat) : NatExpr → Set where
    literal : ∀ {n : Nat} → Accepted bound (literal n)
    successor : ∀ {e : NatExpr} → Accepted bound e → suc (evaluate e) ≤ bound →
      Accepted bound (successor e)
    plus : ∀ {x y : NatExpr} → Accepted bound x → Accepted bound y →
      evaluate x + evaluate y ≤ bound → Accepted bound (plus x y)
    minus : ∀ {x y : NatExpr} → Accepted bound x → Accepted bound y →
      Accepted bound (minus x y)
    times : ∀ {x y : NatExpr} → Accepted bound x → Accepted bound y →
      evaluate x * evaluate y ≤ bound → Accepted bound (times x y)

  emit : Nat → NatExpr → (Nat → Nat → Code) → Code
  emit n (literal m) k = iconst m (k (suc n) n)
  emit n (successor e) k =
    emit n e (λ n₁ r₁ → iconst 1 (binop add r₁ n₁ (k (suc (suc n₁)) (suc n₁))))
  emit n (plus x y) k =
    emit n x (λ n₁ r₁ → emit n₁ y (λ n₂ r₂ → binop add r₁ r₂ (k (suc n₂) n₂)))
  emit n (minus x y) k =
    emit n x (λ n₁ r₁ → emit n₁ y (λ n₂ r₂ →
      if evaluate y ≤ᵇ evaluate x
      then binop sub r₁ r₂ (k (suc n₂) n₂)
      else iconst 0 (k (suc n₂) n₂)))
  emit n (times x y) k =
    emit n x (λ n₁ r₁ → emit n₁ y (λ n₂ r₂ → binop mul r₁ r₂ (k (suc n₂) n₂)))

  ≤-trans : ∀ {l m n} → l ≤ m → m ≤ n → l ≤ n
  ≤-trans z≤n q = z≤n
  ≤-trans (s≤s p) (s≤s q) = s≤s (≤-trans p q)

  plus-one : ∀ n → n + 1 ≡ suc n
  plus-one zero = refl
  plus-one (suc n) = cong suc (plus-one n)

  smaller-sub : ∀ x y → (y ≤ᵇ x) ≡ true → machine sub x y ≡ x - y
  smaller-sub x y smaller rewrite smaller = refl

  larger-sub : ∀ x y → (y ≤ᵇ x) ≡ false → x - y ≡ 0
  larger-sub zero (suc y) larger = refl
  larger-sub (suc x) (suc y) larger = larger-sub x y larger

  -- The emitted code computes the evaluator's value at every bound below
  -- the word size.
  emit-correct : ∀ {bound} e → Accepted bound e → bound ≤ top →
    ∀ env k → Ran env k (emit (length env) e k) (evaluate e)
  emit-correct (literal m) literal fits env k =
    fresh env m k (length env) _ refl refl
  emit-correct (successor e) (successor accepted small) fits env k =
    step (emit-correct e accepted fits env
      (λ n₁ r₁ → iconst 1 (binop add r₁ n₁ (k (suc (suc n₁)) (suc n₁)))))
    where
    v = evaluate e
    step : Ran env (λ n₁ r₁ → iconst 1 (binop add r₁ n₁ (k (suc (suc n₁)) (suc n₁))))
        (emit (length env) e
          (λ n₁ r₁ → iconst 1 (binop add r₁ n₁ (k (suc (suc n₁)) (suc n₁))))) v →
      Ran env k (emit (length env) (successor e) k) (suc v)
    step (ran env₁ grows₁ r₁ found₁ runs₁) =
      after {code′ = iconst 1 added} grows₁ runs₁
        (after {code′ = added} (prefix-snoc env₁ 1) refl
          (fresh (env₁ ∷ʳ 1) (suc v) k (suc (length env₁)) added
            (sym (length-snoc env₁ 1))
            (trans
              (binop-runs (env₁ ∷ʳ 1) add r₁ (length env₁) rest v 1
                (lookup-prefix r₁ (prefix-snoc env₁ 1) found₁)
                (lookup-snoc env₁ 1))
              (cong (λ w → exec ((env₁ ∷ʳ 1) ∷ʳ w) rest)
                (trans (cong wrap (plus-one v))
                  (wrap-small (suc v) (≤-trans small fits)))))))
      where
      rest = k (suc (suc (length env₁))) (suc (length env₁))
      added = binop add r₁ (length env₁) rest
  emit-correct (plus x y) (plus ax ay small) fits env k =
    binary env k (evaluate x) (evaluate y) (evaluate x + evaluate y)
      (λ n → emit n x) (λ n → emit n y)
      (λ r₁ r₂ n₂ → binop add r₁ r₂ (k (suc n₂) n₂))
      (emit-correct x ax fits) (emit-correct y ay fits)
      (λ env′ r₁ r₂ left right →
        fresh env′ _ k (length env′) _ refl
          (trans (binop-runs env′ add r₁ r₂ _ _ _ left right)
            (cong (λ w → exec (env′ ∷ʳ w) (k (suc (length env′)) (length env′)))
              (wrap-small _ (≤-trans small fits)))))
  emit-correct (times x y) (times ax ay small) fits env k =
    binary env k (evaluate x) (evaluate y) (evaluate x * evaluate y)
      (λ n → emit n x) (λ n → emit n y)
      (λ r₁ r₂ n₂ → binop mul r₁ r₂ (k (suc n₂) n₂))
      (emit-correct x ax fits) (emit-correct y ay fits)
      (λ env′ r₁ r₂ left right →
        fresh env′ _ k (length env′) _ refl
          (trans (binop-runs env′ mul r₁ r₂ _ _ _ left right)
            (cong (λ w → exec (env′ ∷ʳ w) (k (suc (length env′)) (length env′)))
              (wrap-small _ (≤-trans small fits)))))
  emit-correct (minus x y) (minus ax ay) fits env k =
    binary env k (evaluate x) (evaluate y) (evaluate x - evaluate y)
      (λ n → emit n x) (λ n → emit n y) finish
      (emit-correct x ax fits) (emit-correct y ay fits) last
    where
    finish : Nat → Nat → Nat → Code
    finish r₁ r₂ n₂ =
      if evaluate y ≤ᵇ evaluate x
      then binop sub r₁ r₂ (k (suc n₂) n₂)
      else iconst 0 (k (suc n₂) n₂)
    last : ∀ env′ r₁ r₂ → lookup env′ r₁ ≡ just (evaluate x) →
      lookup env′ r₂ ≡ just (evaluate y) →
      Ran env′ k (finish r₁ r₂ (length env′)) (evaluate x - evaluate y)
    last env′ r₁ r₂ left right with evaluate y ≤ᵇ evaluate x in order
    ... | true =
      fresh env′ _ k (length env′) _ refl
        (trans (binop-runs env′ sub r₁ r₂ _ _ _ left right)
          (cong (λ w → exec (env′ ∷ʳ w) (k (suc (length env′)) (length env′)))
            (smaller-sub (evaluate x) (evaluate y) order)))
    ... | false =
      fresh env′ _ k (length env′) _ refl
        (cong (λ w → exec (env′ ∷ʳ w) (k (suc (length env′)) (length env′)))
          (sym (larger-sub (evaluate x) (evaluate y) order)))

  returned : ∀ {v} code → Ran [] (λ _ r → out r) code v → exec [] code ≡ just v
  returned code (ran final grows level found runs) = trans runs found

  -- The function `Lower_nat` emits returns the evaluator's value.
  natural-lowered : ∀ {bound} e → Accepted bound e → bound ≤ top →
    exec [] (emit 0 e (λ _ r → out r)) ≡ just (evaluate e)
  natural-lowered e accepted fits =
    returned _ (emit-correct e accepted fits [] (λ _ r → out r))

  ----------------------------------------------------------------------
  -- Booleans

  -- `Lower_bool` inlines saturated selectors: it lowers each operand, binds
  -- it as the selector's next input, and lowers the selector's case tree.
  -- A split on an input branches on its word: zero selects the `false`
  -- branch and any other word the `true` branch. Each branch's result
  -- jumps to a join block whose parameter is the split's value.
  data BoolExpr : Set where
    input : Nat → BoolExpr
    constant : Bool → BoolExpr
    apply : (operand body : BoolExpr) → BoolExpr
    split : Nat → (no yes : BoolExpr) → BoolExpr

  bit : Bool → Nat
  bit false = 0
  bit true = 1

  mutual
    decide : List Nat → BoolExpr → Maybe Nat
    decide env (input i) = lookup env i
    decide env (constant b) = just (bit b)
    decide env (apply operand body) = bound env (decide env operand) body
    decide env (split i no yes) = choose env (lookup env i) no yes

    bound : List Nat → Maybe Nat → BoolExpr → Maybe Nat
    bound env nothing body = nothing
    bound env (just v) body = decide (v ∷ env) body

    choose : List Nat → Maybe Nat → (no yes : BoolExpr) → Maybe Nat
    choose env nothing no yes = nothing
    choose env (just zero) no yes = decide env no
    choose env (just (suc _)) no yes = decide env yes

  -- The SSA level of each input, newest first.
  level : List Nat → Nat → Nat
  level [] i = zero
  level (ℓ ∷ ρ) zero = ℓ
  level (ℓ ∷ ρ) (suc i) = level ρ i

  lower-bool : Nat → List Nat → BoolExpr → (Nat → Nat → Code) → Code
  lower-bool n ρ (input i) k = k n (level ρ i)
  lower-bool n ρ (constant b) k = iconst (bit b) (k (suc n) n)
  lower-bool n ρ (apply operand body) k =
    lower-bool n ρ operand (λ n₁ r₁ → lower-bool n₁ (r₁ ∷ ρ) body k)
  lower-bool n ρ (split i no yes) k =
    diamond (level ρ i) (lower-bool n ρ yes (λ _ r → out r))
      (lower-bool n ρ no (λ _ r → out r)) (k (suc n) n)

  -- Each input's level holds the input's value.
  Sim : List Nat → List Nat → List Nat → Set
  Sim env ρ menv = ∀ i v → lookup env i ≡ just v → lookup menv (level ρ i) ≡ just v

  sim-prefix : ∀ {env ρ menv menv′} → Prefix menv menv′ → Sim env ρ menv →
    Sim env ρ menv′
  sim-prefix grows sim i v found = lookup-prefix _ grows (sim i v found)

  sim-bind : ∀ {env ρ menv r v} → Sim env ρ menv → lookup menv r ≡ just v →
    Sim (v ∷ env) (r ∷ ρ) menv
  sim-bind sim found zero v refl = found
  sim-bind sim found (suc i) v value = sim i v value

  exits : ∀ {env code v} → Ran env (λ _ r → out r) code v → exec env code ≡ just v
  exits (ran final grows level found runs) = trans runs found

  diamond-no : ∀ env c yes no rest {v} → lookup env c ≡ just zero →
    exec env no ≡ just v → exec env (diamond c yes no rest) ≡ exec (env ∷ʳ v) rest
  diamond-no env c yes no rest picked result rewrite picked | result = refl

  diamond-yes : ∀ env c yes no rest {v w} → lookup env c ≡ just (suc w) →
    exec env yes ≡ just v → exec env (diamond c yes no rest) ≡ exec (env ∷ʳ v) rest
  diamond-yes env c yes no rest picked result rewrite picked | result = refl

  bool-correct : ∀ e env ρ menv k {v} → Sim env ρ menv → decide env e ≡ just v →
    Ran menv k (lower-bool (length menv) ρ e k) v
  bool-correct (input i) env ρ menv k sim found =
    ran menv (prefix-refl menv) (level ρ i) (sim i _ found) refl
  bool-correct (constant b) env ρ menv k sim refl =
    fresh menv (bit b) k (length menv) _ refl refl
  bool-correct (apply operand body) env ρ menv k sim decided
    with decide env operand in operand-value
  ... | just x =
    next (bool-correct operand env ρ menv
      (λ n₁ r₁ → lower-bool n₁ (r₁ ∷ ρ) body k) sim operand-value)
    where
    next : Ran menv (λ n₁ r₁ → lower-bool n₁ (r₁ ∷ ρ) body k)
        (lower-bool (length menv) ρ operand
          (λ n₁ r₁ → lower-bool n₁ (r₁ ∷ ρ) body k)) x →
      Ran menv k (lower-bool (length menv) ρ (apply operand body) k) _
    next (ran menv₁ grows₁ r₁ found₁ runs₁) =
      after grows₁ runs₁
        (bool-correct body (x ∷ env) (r₁ ∷ ρ) menv₁ k
          (sim-bind {env} {ρ} {menv₁} {r₁} {x}
            (sim-prefix {env} {ρ} grows₁ sim) found₁) decided)
  bool-correct (split i no yes) env ρ menv k sim decided
    with lookup env i in slot
  ... | just zero =
    fresh menv _ k (length menv) _ refl
      (diamond-no menv (level ρ i) _ _ _ (sim i zero slot)
        (exits (bool-correct no env ρ menv (λ _ r → out r) sim decided)))
  ... | just (suc w) =
    fresh menv _ k (length menv) _ refl
      (diamond-yes menv (level ρ i) _ _ _ (sim i (suc w) slot)
        (exits (bool-correct yes env ρ menv (λ _ r → out r) sim decided)))

  -- The function `Lower_bool` emits returns the evaluator's value.
  boolean-lowered : ∀ e {v} → decide [] e ≡ just v →
    exec [] (lower-bool 0 [] e (λ _ r → out r)) ≡ just v
  boolean-lowered e decided =
    exits (bool-correct e [] [] [] (λ _ r → out r) (λ i v ()) decided)

  -- Both backends share the checked expressions. The JIT emits a constant
  -- return after folding the expression. Compare their modeled executions.
  residual : Nat → Code
  residual n = iconst n (out 0)

  natural-backends-agree : ∀ {bound} e → Accepted bound e → bound ≤ top →
    exec [] (emit 0 e (λ _ r → out r)) ≡ exec [] (residual (evaluate e))
  natural-backends-agree = natural-lowered

  boolean-backends-agree : ∀ e {v} → decide [] e ≡ just v →
    exec [] (lower-bool 0 [] e (λ _ r → out r)) ≡ exec [] (residual v)
  boolean-backends-agree = boolean-lowered

-- With a four-bit word, a sum the lowering would refuse wraps: the bound
-- hypothesis of `natural-lowered` is needed.
_ : Machine.exec 15 []
      (Machine.emit 15 0
        (Machine.plus (Machine.literal 9) (Machine.literal 9)) (λ _ r → out r))
    ≡ just 2
_ = refl

-- Subtraction truncates: the emitted function returns a zero constant.
_ : Machine.exec 15 []
      (Machine.emit 15 0
        (Machine.minus (Machine.literal 4) (Machine.literal 9)) (λ _ r → out r))
    ≡ just 0
_ = refl

-- `implies a b` splits on `a` and returns `b` or `true`.
_ : Machine.exec 15 []
      (Machine.lower-bool 15 0 []
        (Machine.apply (Machine.constant true)
          (Machine.apply (Machine.constant false)
            (Machine.split 1 (Machine.constant true) (Machine.input 0))))
        (λ _ r → out r))
    ≡ just 0
_ = refl

-- This is a specification proof about a model of the emitted code, not a
-- refinement proof of `Lower_nat`, `Lower_bool`, or Cranelift. The model
-- omits the checked HIR and its inlining of definitions (terms here are
-- already inlined), the visit and command-word budgets, constructor layout
-- validation, nested splits on later inputs (each split here sees the
-- inputs bound so far), block ordering, and the host calling convention.
-- Cranelift's code generation and the I64 ABI are assumed to implement the
-- machine. `lower_test.ml` runs every enumerated small program through the
-- native lowering and the evaluator.
