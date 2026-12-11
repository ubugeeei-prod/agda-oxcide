-- Pinned Agda 2.8.0 rejects this module with [InstanceNoCandidate]:
-- No instance of type C A was found in scope.

{-# OPTIONS --without-K #-}

module unnamed_arrow_domain where

-- Agda checks the non-dependent function type [{{C A}} → B] without its
-- domain in the context, so the domain is no candidate in [B]. Written
-- [{{_ : C A}} → B], the binder would be one.

postulate
  C : Set → Set
  m : {A : Set} {{_ : C A}} → A → Set
  q : {A : Set} → {{C A}} → (x : A) → m x
