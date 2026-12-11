let describe = Test.describe

open Source_cases

let () =
  describe "binders" @@ fun it ->
  it "should infer the types of untyped irrelevant binders" (fun () ->
      let declarations = {|
At : .(n : ℕ) → Set
At n = ℕ
|} in
      accepts
        (declarations
       ^ {|
forget : ∀ .{n} → .(p : At n) → ℕ
forget {n} p = 3

checked : forget {0} 2 ≡ 3
checked = refl

both : ∀ .(m n) .{{k}} → .(p : At m) .(q : At n) .(r : At k) → ℕ
both m n {{k}} p q r = 7

constant : .(n : ℕ) → ℕ
constant = λ .n → 7
|}
        );
      rejects
        (declarations ^ {|
leak : ∀ .{n} → .(p : At n) → ℕ
leak {n} p = n
|})
        "n is irrelevant");
  let sigma = "open import Agda.Builtin.Sigma using (Σ; _,_; fst; snd)\n" in
  it "should ensure that a binder may take a record apart" (fun () ->
      (* The names of the pattern stand for the projections in the rest of the
     type. *)
      accepts
        (sigma
       ^ {|
second : {A : Set} {B : A → Set} → ((a , b) : Σ A B) → B a
second (x , y) = y
use : second {B = λ _ → ℕ} (1 , 2) ≡ 2
use = refl
sum : ((m , n) : Σ ℕ (λ _ → ℕ)) → Σ ℕ (λ k → k ≡ m + n)
sum (m , n) = m + n , refl
nested : ((a , (b , c)) : Σ ℕ (λ _ → Σ ℕ (λ _ → ℕ))) → a + b + c ≡ c + b + a → ℕ
nested (a , (b , c)) eq = a
|}
        );
      (* They shadow variables of the same name. *)
      accepts
        (sigma
       ^ {|
open import Agda.Primitive using (Level)
f : {a : Level} {A : Set a} {B : A → Set a} → ((a , b) : Σ A B) → B a
f (x , y) = y
|}
        );
      (* And they are gone after the type. *)
      rejects
        (sigma ^ "g : ((m , n) : Σ ℕ (λ _ → ℕ)) → ℕ\ng p = m\n")
        "not in scope: m";
      (* Only a record with eta is its constructor applied to its projections. *)
      rejects "g : ((suc n) : ℕ) → n ≡ n\ng m = refl\n"
        "a pattern binder needs the constructor of a record with eta";
      rejects
        (sigma ^ "g : ((a , b , c) : Σ ℕ (λ _ → ℕ)) → ℕ\ng p = 0\n")
        "a pattern binder needs the constructor of a record with eta");
  it "should ensure that a let may take a record apart" (fun () ->
      let product = sigma ^ "_×_ : Set → Set → Set\nA × B = Σ A (λ _ → B)\n" in
      accepts
        (product
       ^ {|
sum : ℕ × (ℕ × ℕ) → ℕ
sum p = let a , b , c = p in a + b + c
t : sum (1 , (2 , 3)) ≡ 6
t = refl
swap : ℕ × ℕ → ℕ × ℕ
swap p = let (a , b) = p in b , a
u : swap (1 , 2) ≡ (2 , 1)
u = refl
-- The value need not be a variable, and later bindings see the names.
both : ℕ → ℕ
both n = let x , y = (n , suc n)
             z = x + y
         in z
v : both 2 ≡ 5
v = refl
consecutive : ℕ × (ℕ × ℕ) → ℕ
consecutive p = let a , rest = p
                    b , c    = rest
                in a + b + c
w : consecutive (1 , (2 , 3)) ≡ 6
w = refl
|}
        );
      (* Only a pattern that cannot fail is a binding, *)
      rejects "bad : ℕ → ℕ\nbad n = let suc m = n in m\n"
        "a pattern binder needs the constructor of a record with eta";
      (* and only in a let. *)
      rejects
        (product ^ "bad : ℕ × ℕ → ℕ\nbad p = a\n  where\n  a , b = p\n")
        "missing type signature for _,_");
  it
    "should ensure that a pattern binder may name the whole and stand in a \
     module telescope" (fun () ->
      let product = sigma ^ "_×_ : Set → Set → Set\nA × B = Σ A (λ _ → B)\n" in
      accepts
        (product
       ^ {|
f : (p@(a , b) : ℕ × ℕ) → a + b ≡ fst p + snd p
f q = refl
module M (p@(a , b) : ℕ × ℕ) where
  sum : ℕ
  sum = a + b
  whole : ℕ × ℕ
  whole = p
module N ((a , b) : ℕ × ℕ) where
  second : ℕ
  second = b
t₁ : M.sum (1 , 2) ≡ 3
t₁ = refl
t₂ : M.whole (1 , 2) ≡ (1 , 2)
t₂ = refl
t₃ : N.second (1 , 2) ≡ 2
t₃ = refl
|}
        );
      (* The names of the pattern are known inside the module only, and are not
     among what it exports. *)
      rejects
        (product
       ^ "module M (p@(a , b) : ℕ × ℕ) where\n\
         \  sum : ℕ\n\
         \  sum = a + b\n\
          leak : ℕ\n\
          leak = a\n")
        "not in scope: a";
      rejects
        (product
       ^ "module M (p@(a , b) : ℕ × ℕ) where\n\
         \  sum : ℕ\n\
         \  sum = a + b\n\
          x : ℕ\n\
          x = M.a (1 , 2)\n")
        "not in scope: M.a");
  it "should reject binder patterns that are not complete constructors"
    (fun () ->
      let pair =
        "record Pair : Set where\n\
        \  constructor mk\n\
        \  field\n\
        \    first second : ℕ\n"
      in
      rejects
        (pair ^ "f : Pair → ℕ\nf p = let (mk a) = p in a\n")
        "too few arguments in a constructor pattern";
      rejects
        (pair ^ "f : Pair → ℕ\nf p = let (mk 1 b) = p in b\n")
        "a pattern binder needs the constructor of a record with eta");
  it "should read a binder pattern as a clause pattern" (fun () ->
      let has =
        {|
record Has : Set where
  constructor has
  field
    {d} : ℕ
    .{{same}} : d ≡ d
    x : ℕ
pattern h {d} x = has {d = d} x
|}
      in
      (* A synonym, a hidden field given by name, and hidden fields left
         out. *)
      accepts
        (has
       ^ {|
f : Has → ℕ
f = λ (h {d} x) → d + x
g : Has → ℕ
g = λ (has y) → y
k : f (has {d = 2} {{refl}} 3) ≡ 5
k = refl
|}
        );
      rejects
        (has ^ "f : Has → ℕ\nf = λ (has {{s}} y) → y\n")
        "an irrelevant record field in a lambda binder");
  it "should make the instance fields of a lambda binder candidates" (fun () ->
      let records =
        {|
record NZ (n : ℕ) : Set where
  field ok : ℕ
record Irr : Set where
  constructor irr
  field
    {d} : ℕ
    .{{same}} : NZ d
    x : ℕ
record Rel : Set where
  constructor rel
  field
    {d} : ℕ
    {{same}} : NZ d
    x : ℕ
erased : ∀ {n} → .{{NZ n}} → ℕ
erased = 0
needed : ∀ {n} → {{NZ n}} → ℕ
needed {{z}} = NZ.ok z
|}
      in
      accepts
        (records
       ^ {|
f : Irr → ℕ
f = λ (irr {d} x) → erased {d}
g : Rel → ℕ
g = λ (rel {d} x) → needed {d}
seven : g (rel {d = 0} {{record { ok = 7 }}} 1) ≡ 7
seven = refl
|}
        );
      (* An irrelevant field cannot give a relevant instance. *)
      rejects
        (records ^ "bad : Irr → ℕ\nbad = λ (irr {d} x) → needed {d}\n")
        "No instance of type")
