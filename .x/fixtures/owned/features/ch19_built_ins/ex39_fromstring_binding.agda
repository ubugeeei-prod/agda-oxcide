-- feature: built_ins/literal_overloading
-- expect: accept
module ch19_built_ins.ex39_fromstring_binding where

-- The literal overloading machinery is driven by the `FROMNAT`, `FROMNEG`,
-- and `FROMSTRING` built-ins; here `FROMSTRING` is bound to a plain
-- function.

open import Agda.Builtin.String

record Name : Set where
  constructor name
  field text : String

fromString : String → Name
fromString = name

{-# BUILTIN FROMSTRING fromString #-}

alice : Name
alice = "alice"
