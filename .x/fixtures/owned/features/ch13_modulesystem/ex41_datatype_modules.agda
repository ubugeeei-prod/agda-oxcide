-- feature: module_system/datatype_modules_and_record_modules
-- expect: accept
-- note: adapted from the Agda user manual (module-system), MIT license
module ch13_modulesystem.ex41_datatype_modules where

-- Each data type defines a module of its constructors, so overloaded
-- constructors can be qualified by their type: `Nat₂.suc` or `Fin.suc`.

open import Agda.Builtin.Equality

data Nat₂ : Set where
  zero : Nat₂
  suc  : Nat₂ → Nat₂

data Fin : Nat₂ → Set where
  zero : ∀ {n} → Fin (suc n)
  suc  : ∀ {n} → Fin n → Fin (suc n)

inj : (n m : Nat₂) → Nat₂.suc n ≡ suc m → n ≡ m
inj .m m refl = refl

lastOfTwo : Fin (Nat₂.suc (Nat₂.suc Nat₂.zero))
lastOfTwo = Fin.suc Fin.zero
