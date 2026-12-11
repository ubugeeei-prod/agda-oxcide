-- feature: instance_arguments/dependent_instances
-- expect: accept
-- An instance argument may quantify over an implicit argument:
-- `{{∀ {x} → Eq (B x)}}` provides equality on every fibre of `Σ A B`.
-- note: adapted from the Agda user manual (instance-arguments), MIT license
module ch38_instancearguments.ex13_dependent_instances where

open import Agda.Primitive
open import Agda.Builtin.Equality

data Maybe {a} (A : Set a) : Set a where
  nothing : Maybe A
  just    : A → Maybe A

record Eq {a} (A : Set a) : Set a where
  field _==_ : (x y : A) → Maybe (x ≡ y)

open Eq {{...}} public

data Σ {a b} (A : Set a) (B : A → Set b) : Set (a ⊔ b) where
  _,_ : (x : A) → B x → Σ A B

instance
  eqΣ : ∀ {a b} {A : Set a} {B : A → Set b} → {{Eq A}} →
        {{∀ {x} → Eq (B x)}} → Eq (Σ A B)
  _==_ {{eqΣ}} (x , y) (x₁ , y₁) with x == x₁
  _==_ {{eqΣ}} (x , y) (x₁ , y₁)    | nothing = nothing
  _==_ {{eqΣ}} (x , y) (.x , y₁)    | just refl with y == y₁
  _==_ {{eqΣ}} (x , y) (.x , y₁)    | just refl    | nothing   = nothing
  _==_ {{eqΣ}} (x , y) (.x , .y)    | just refl    | just refl = just refl
