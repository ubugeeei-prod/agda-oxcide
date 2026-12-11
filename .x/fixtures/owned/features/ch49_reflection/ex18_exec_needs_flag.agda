-- feature: reflection/system-calls
-- expect: reject
-- agda-error: Option --allow-exec needed to call external commands from macros
module ch49_reflection.ex18_exec_needs_flag where

-- `execTC` runs an external program during type checking. It is refused
-- unless --allow-exec is given.

open import Agda.Builtin.List
open import Agda.Builtin.Reflection
open import Agda.Builtin.Reflection.External
open import Agda.Builtin.Sigma
open import Agda.Builtin.String
open import Agda.Builtin.Unit

macro
  echo : Term → TC ⊤
  echo hole =
    bindTC (execTC "echo" ("hello" ∷ []) "") λ where
      (_ , out , _) → unify hole (lit (string out))

greeting : String
greeting = echo
