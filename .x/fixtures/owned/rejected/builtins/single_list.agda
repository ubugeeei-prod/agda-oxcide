-- Pinned Agda 2.8.0 rejects this module with [BuiltinMustBeData].

module single_list where

data L (A : Set) : Set where
  nil : L A

{-# BUILTIN LIST L #-}
