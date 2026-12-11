-- feature: termination_checking/primitive_recursion
-- expect: reject
-- agda-error: [TerminationIssue]
-- note: The simplest false proof: a definition that calls itself on the same
-- note: argument would inhabit every type, including ⊥.
module ch26_termination_checking.ex02_self_call_false_proof where

data ⊥ : Set where

loop : ⊥
loop = loop
