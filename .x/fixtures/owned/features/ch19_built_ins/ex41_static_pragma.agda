-- feature: built_ins/static_values
-- expect: accept
module ch19_built_ins.ex41_static_pragma where

-- `STATIC` marks a definition, typically an interpreter, to be normalised
-- before compilation; type checking is unaffected.

open import Agda.Builtin.Nat

data Expr : Set where
  lit  : Nat → Expr
  plus : Expr → Expr → Expr

eval : Expr → Nat
eval (lit n)    = n
eval (plus a b) = eval a + eval b

{-# STATIC eval #-}
