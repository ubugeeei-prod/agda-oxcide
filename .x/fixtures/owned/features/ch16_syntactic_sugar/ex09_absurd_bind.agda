-- feature: syntactic_sugar/do_notation/desugaring
-- expect: accept
module ch16_syntactic_sugar.ex09_absurd_bind where

-- `() ← m` desugars to `m >>= λ ()`, ending the block when the bound type
-- is empty.

data ⊥ : Set where

record Box (A : Set) : Set where
  constructor box
  field
    unbox : A

_>>=_ : {A B : Set} → Box A → (A → Box B) → Box B
box a >>= f = f a

impossible : {B : Set} → Box ⊥ → Box B
impossible m = do
  () ← m

data Trigger : Set where
  trigger : Trigger

afterBind : {B : Set} → Box ⊥ → Box B
afterBind m = do
  trigger ← box trigger
  let source = m
  unused@(()) ← source
