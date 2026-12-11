-- feature: with_abstraction/termination
-- expect: reject
-- agda-error: [TerminationIssue]
-- The termination checker sees the generated helper, which receives only
-- `n`; the call `fails [ n ]` is not seen as smaller than `fails [ suc n ]`.
-- note: adapted from the Agda user manual (with-abstraction), MIT license
module ch23_withabstraction.ex25_termination_under_abstraction where

open import Agda.Builtin.Nat

postulate
  some-stuff : Nat

data D : Set where
  [_] : Nat → D

fails : D → Nat
fails [ zero  ] = zero
fails [ suc n ] with some-stuff
... | _ = fails [ n ]
