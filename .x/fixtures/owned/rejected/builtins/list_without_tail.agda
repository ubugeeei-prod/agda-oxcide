-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module list_without_tail where

data L (A : Set) : Set where
  nil : L A
  cons : A → A → L A

{-# BUILTIN LIST L #-}
