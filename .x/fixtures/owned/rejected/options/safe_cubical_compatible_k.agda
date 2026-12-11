-- Pinned Agda 2.8.0 rejects this module with [SafeFlagPragma].

{-# OPTIONS --safe --cubical-compatible --with-K #-}

-- Cubical constructions refute K, so --safe forbids asking for both.
module safe_cubical_compatible_k where
