-- Pinned Agda 2.8.0 rejects this module with [VariableIsIrrelevant].

module irrelevant_type where

identity : .(A : Set) → A → A
identity A x = x
