{-# OPTIONS --cubical #-}
-- feature: cubical/transport
-- expect: accept
module ch45_cubical.ex29_transp_type_formers where

-- `transp` computes by the type former of its line. Along a universe, a
-- datatype without parameters, or a builtin type such as `String`, it is
-- the identity. Along a function type, it transports the argument
-- backwards along the domain and the result forwards along the codomain.

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat
open import Agda.Builtin.String
open import ch45_cubical.ex01_path_basics

nat : (n : Nat) (φ : I) → transp (λ _ → Nat) φ n ≡ n
nat n φ = refl

universe : (A : Set) → transp (λ _ → Set) i0 A ≡ A
universe A = refl

string : (s : String) → transp (λ _ → String) i0 s ≡ s
string s = refl

function : (f : Nat → Bool) (i : I) → transp (λ _ → Nat → Bool) i f ≡ f
function f i = refl

backwards : (p : Nat ≡ Nat) (f : Nat → Nat) (n : Nat) →
            transp (λ i → p i → Nat) i0 f n ≡ f (transp (λ i → p (~ i)) i0 n)
backwards p f n = refl

forwards : {A B : Set} (p : A ≡ B) (f : Nat → A) (n : Nat) →
           transp (λ i → Nat → p i) i0 f n ≡ transp (λ i → p i) i0 (f n)
forwards p f n = refl

dependent : (P : Nat → Set) (f : (n : Nat) → P n) (n : Nat) →
            transp (λ _ → (n : Nat) → P n) i0 f n ≡ transp (λ _ → P n) i0 (f n)
dependent P f n = refl
