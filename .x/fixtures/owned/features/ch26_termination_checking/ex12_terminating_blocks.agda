-- feature: termination_checking/terminating_pragma
-- expect: accept
-- TERMINATING may precede an old-style mutual block, sit inside it, or
-- precede any definition in a new-style mutual block.
-- note: adapted from the Agda user manual (termination-checking), MIT license
module ch26_termination_checking.ex12_terminating_blocks where

postulate A : Set

{-# TERMINATING #-}
mutual
  c : A
  c = d

  d : A
  d = c

mutual
  {-# TERMINATING #-}
  e : A
  e = f

  f : A
  f = e

g : A
h : A

g = h
{-# TERMINATING #-}
h = g
