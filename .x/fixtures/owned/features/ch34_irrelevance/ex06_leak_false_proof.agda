-- feature: irrelevance/restrictions
-- expect: reject
-- agda-error: Variable b is declared irrelevant, so it cannot be used here
-- note: If an irrelevant argument could be returned, then `leak true` and
-- note: `leak false` would be equal by irrelevance, proving true ≡ false.
module ch34_irrelevance.ex06_leak_false_proof where

open import Agda.Builtin.Bool
open import Agda.Builtin.Equality

data ⊥ : Set where

leak : .Bool → Bool
leak b = b

same : leak true ≡ leak false
same = refl

true≢false : true ≡ false → ⊥
true≢false ()

absurd : ⊥
absurd = true≢false same
