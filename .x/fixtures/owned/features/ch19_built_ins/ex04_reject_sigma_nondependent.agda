-- feature: built_ins/sigma
-- expect: reject
-- agda-error: Set la != Set
module ch19_built_ins.ex04_reject_sigma_nondependent where

-- `SIGMA` needs the dependent shape; a non-dependent product is rejected.

record _×_ (A B : Set) : Set where
  constructor _,_
  field
    fst : A
    snd : B

{-# BUILTIN SIGMA _×_ #-}
