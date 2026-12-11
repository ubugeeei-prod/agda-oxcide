-- Pinned Agda 2.8.0 rejects this module with [RecursiveRecordNeedsInductivity].

{-# OPTIONS --safe --without-K #-}
module recursive_group where

-- A record that reaches itself through another datatype of its group.
data Node : Set
record Link : Set

data Node where
  node : Link → Node

record Link where
  field
    target : Node
