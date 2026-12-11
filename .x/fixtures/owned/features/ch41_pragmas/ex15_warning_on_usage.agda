-- feature: pragmas/warning_on
-- expect: accept
-- WARNING_ON_USAGE attaches a warning to a name and WARNING_ON_IMPORT to
-- the module; warnings do not make checking fail.
-- note: adapted from the Agda user manual (pragmas), MIT license
module ch41_pragmas.ex15_warning_on_usage where

id : {A : Set} → A → A
id x = x

λx→x : {A : Set} → A → A
λx→x = id

{-# WARNING_ON_USAGE λx→x "DEPRECATED: Use `id` instead of `λx→x`" #-}
{-# WARNING_ON_IMPORT "DEPRECATED: Use another module" #-}
