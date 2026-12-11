-- feature: reflection/unquoting-declarations
-- expect: accept
-- note: adapted from the Agda user manual (reflection), MIT license
module ch49_reflection.ex12_declare_and_define where

-- `unquoteDecl` brings new names into scope. Its metaprogram must both
-- declare them with `declareDef` and define them.

open import Agda.Builtin.Equality
open import Agda.Builtin.Reflection
open import Agda.Builtin.Unit
open import ch49_reflection.ex11_define_declared

makeIdentity : Name → TC ⊤
makeIdentity f =
  bindTC (quoteTC ({A : Set} (x : A) → A)) λ type →
  bindTC (declareDef (argOf visible f) type) λ _ →
  defineIdentity f

unquoteDecl identity′ = makeIdentity identity′

checkPrimed : identity′ tt ≡ tt
checkPrimed = refl
