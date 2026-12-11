-- feature: recordtypes/records with anonymous constructors
-- expect: accept
-- note: adapted from the Agda user manual (record-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch09_recordtypes.ex08_anonymous_constructorname where

-- Without a `constructor` directive the generated constructor is still
-- reachable as `Record.constructor`, in expressions, quotes, and pragmas.

open import Agda.Builtin.Nat
open import Agda.Builtin.Reflection

record Anon (A B : Set) : Set where
  field
    fst : A
    snd : B

a45 : Anon Nat Nat
a45 = Anon.constructor 4 5

quoted : Name
quoted = quote Anon.constructor

{-# INLINE Anon.constructor #-}
