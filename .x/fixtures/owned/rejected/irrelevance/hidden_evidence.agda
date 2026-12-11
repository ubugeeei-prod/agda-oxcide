-- Pinned Agda 2.8.0 rejects this module with [UnsolvedMetaVariables].

{-# OPTIONS --safe #-}

module hidden_evidence where

-- An omitted hidden irrelevant argument is a metavariable that must be
-- solved. Erasing it without evidence would prove the empty type.

data ⊥ : Set where

f : .{p : ⊥} → ⊥
f {()}

boom : ⊥
boom = f
