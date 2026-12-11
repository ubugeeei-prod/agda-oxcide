-- Pinned Agda 2.8.0 rejects this module with [VariableIsIrrelevant].

module irrelevant_use where

open import Agda.Builtin.Nat

use : .Nat → Nat
use n = n
