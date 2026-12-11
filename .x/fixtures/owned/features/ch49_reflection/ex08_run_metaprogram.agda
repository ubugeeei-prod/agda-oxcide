-- feature: reflection/macros
-- expect: accept
module ch49_reflection.ex08_run_metaprogram where

-- `unquote m` creates a hole, runs `m` on its quoted form, and returns the
-- solved hole. Macros desugar to this form.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat
open import Agda.Builtin.Reflection
open import Agda.Builtin.Unit

three : Nat
three = unquote (λ hole → unify hole (lit (nat 3)))

threeIsThree : three ≡ 3
threeIsThree = refl
