-- feature: instance_arguments/declaring
-- expect: reject
-- agda-error: [InstanceSearchDepthExhausted]
-- Instances are not termination checked; a looping instance is cut off by
-- the instance search depth.
module ch38_instancearguments.ex07_search_depth where

record Eq (A : Set) : Set where
  field eq : A → A → A

postulate
  X : Set

instance
  loop : {A : Set} → {{Eq A}} → Eq A
  loop {{e}} = e

it : {A : Set} → {{A}} → A
it {{x}} = x

needed : Eq X
needed = it
