-- Pinned Agda 2.8.0 rejects this module with [SafeFlagPostulate].

{-# OPTIONS --safe #-}

module safe_axiom where

postulate
  anything : (A : Set) → A
