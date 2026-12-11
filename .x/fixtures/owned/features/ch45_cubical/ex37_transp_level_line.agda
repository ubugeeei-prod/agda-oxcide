{-# OPTIONS --cubical #-}
-- feature: cubical/transport
-- expect: accept
module ch45_cubical.ex37_transp_level_line where

-- Transport along a line of universes is the identity even when the
-- level varies along the line. Under a path between two levels this puts
-- `Set` in `Set`, which is why such a path cannot be built.

open import ch45_cubical.ex01_path_basics

module _ (p : lsuc lzero ≡ lzero) where
  U : Set
  U = transp (λ i → Set (p i)) i0 Set

  inU : Set → U
  inU A = A
