{-# OPTIONS --erasure #-}
-- feature: reflection/argumentless_alias_names
-- expect: reject
-- agda-error: [DefinitionIsErased]
module ch49_reflection.ex25_reject_erased_alias_use where

-- A quoted name can represent an erased alias, but unquoting its definition
-- checks the alias's erasure in the context of the hole.

open import Agda.Builtin.Bool
open import Agda.Builtin.List
open import Agda.Builtin.Reflection
open import ch49_reflection.ex24_argumentless_alias_names

bad : Bool
bad = unquote (give (def (quote T.Erased.value) []))
