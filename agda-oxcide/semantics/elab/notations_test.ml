open Test_support
open Source_cases

let sigma =
  "open import Agda.Builtin.Sigma using (Σ; _,_)\n\
   infix 2 Σ-syntax\n\
   Σ-syntax : (A : Set) → (A → Set) → Set\n\
   Σ-syntax = Σ\n\
   syntax Σ-syntax A (λ x → B) = Σ[ x ∈ A ] B\n"

let a_syntax_declaration_gives_a_name_a_notation () =
  (* A hole that the declaration puts under a λ binds its name in the hole
     it is bound in. *)
  accepts
    (sigma
   ^ {|
two : Σ[ n ∈ ℕ ] n ≡ 2
two = 2 , refl
nested : Σ[ m ∈ ℕ ] Σ[ n ∈ ℕ ] m + n ≡ 3
nested = 1 , 2 , refl
_×_ : Set → Set → Set
A × B = Σ[ x ∈ A ] B
|}
    );
  rejects (sigma ^ "bad : Σ[ n ∈ ℕ ] n ≡ 2\nbad = 3 , refl\n") "!=<";
  (* The bound name is not in scope in the other holes. *)
  rejects (sigma ^ "bad : Set\nbad = Σ[ n ∈ n ≡ 2 ] ℕ\n") "not in scope: n";
  rejects (sigma ^ "bad : Set\nbad = Σ[ 1 + 1 ∈ ℕ ] ℕ\n") "a name is expected";
  (* Holes may stand outside the parts, and the notation has the fixity of
     its name. *)
  accepts
    {|
trans : {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl q = q
infixr 2 step
step : {A : Set} (x : A) {y z : A} → y ≡ z → x ≡ y → x ≡ z
step x q p = trans p q
syntax step x q p = x ≡⟨ p ⟩ q
infix 3 _∎
_∎ : {A : Set} (x : A) → x ≡ x
x ∎ = refl
chain : 1 + 1 ≡ 2
chain = 1 + 1 ≡⟨ refl ⟩ 2 ≡⟨ refl ⟩ 2 ∎
|}

let a_notation_must_fit_its_name () =
  let declared notation = "f : ℕ → ℕ → ℕ\nf m n = m + n\n" ^ notation ^ "\n" in
  accepts (declared "syntax f m n = m ⊞ n" ^ "a : 1 ⊞ 2 ≡ 3\na = refl\n");
  (* The holes are filled in the order of the name's arguments, not in the
     order of the notation. *)
  accepts
    ("g : ℕ → List ℕ → List ℕ\ng n xs = n ∷ xs\nsyntax g n xs = xs ◂ n\n"
   ^ "a : ([] ◂ 1) ≡ 1 ∷ []\na = refl\n");
  rejects (declared "syntax h m n = m ⊞ n") "not in scope: h";
  rejects
    (declared "syntax f m n = m ⊞")
    "the notation does not mention this hole";
  rejects (declared "syntax f m n = m ⊞ n ⊞ m") "this hole occurs twice";
  rejects (declared "syntax f m m = m ⊞ m") "this name is used for two holes";
  rejects (declared "syntax f m n = m n") "a notation needs a name part";
  rejects (declared "syntax f m n = m ⊞ ⊞ n") "two name parts in a row"

let a_notation_is_imported_with_its_name () =
  let library =
    ( "Lib",
      "module Lib where\n\
       open import Agda.Builtin.Nat using (_+_) renaming (Nat to ℕ)\n\
       infixl 6 plus\n\
       plus : ℕ → ℕ → ℕ\n\
       plus m n = m + n\n\
       syntax plus m n = m ⊞ n\n\
       other : ℕ\n\
       other = 0\n" )
  in
  let modules = [ library ] in
  accepts ~modules "open import Lib\na : 1 ⊞ 2 ⊞ 3 ≡ 6\na = refl\n";
  accepts ~modules "open import Lib using (plus)\na : 1 ⊞ 2 ≡ 3\na = refl\n";
  accepts ~modules
    "open import Lib renaming (plus to add)\na : 1 ⊞ 2 ≡ 3\na = refl\n";
  rejects ~modules "open import Lib using (other)\na : ℕ\na = 1 ⊞ 2\n"
    "is not a function type";
  rejects ~modules "open import Lib hiding (plus)\na : ℕ\na = 1 ⊞ 2\n"
    "is not a function type"

let a_qualified_operator_keeps_its_namespace_and_fixity () =
  accepts
    {|
module Arithmetic where
  module Left where
    infixl 6 _⋄_
    _⋄_ : ℕ → ℕ → ℕ
    x ⋄ y = x + x + y

  module Right where
    infixr 6 _⋄_
    _⋄_ : ℕ → ℕ → ℕ
    x ⋄ y = x + x + y

module Alias = Arithmetic

module _ (_⋄_ : ℕ → ℕ → ℕ) where
  left : (1 Alias.Left.⋄ 2 Alias.Left.⋄ 3) ≡ 11
  left = refl
  right : (1 Alias.Right.⋄ 2 Alias.Right.⋄ 3) ≡ 9
  right = refl

record Ops : Set where
  infixl 1 _∘_
  field _∘_ : ℕ → ℕ → ℕ

module _ (o : Ops) where
  module A = Ops o
  equal : (1 A.∘ 2) ≡ A._∘_ 1 2
  equal = refl
|};
  rejects
    {|
module Hidden where
  private
    _⋄_ : ℕ → ℕ → ℕ
    x ⋄ y = x + y
bad : ℕ
bad = 1 Hidden.⋄ 2
|}
    "is not a function type";
  rejects
    {|
module M where
  op : ℕ
  op = 1
  _op_ : (ℕ → ℕ → ℕ) → ℕ → ℕ
  f op n = f n n
bad : ℕ
bad = _+_ M.op 2
|}
    "ambiguous"

let () =
  describe "notations"
    [
      it "should ensure that a syntax declaration gives a name a notation"
        a_syntax_declaration_gives_a_name_a_notation;
      it "should ensure that a notation must fit its name"
        a_notation_must_fit_its_name;
      it "should ensure that a notation is imported with its name"
        a_notation_is_imported_with_its_name;
      it "should resolve a qualified operator through its module's fixity"
        a_qualified_operator_keeps_its_namespace_and_fixity;
    ]
