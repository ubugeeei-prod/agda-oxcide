-- feature: sized-types/option
-- expect: reject
-- agda-error: Importing module Agda.Builtin.Size using the --sized-types flag
module ch43_sized_types.ex04_sizes_need_flag where

-- Sized types are off by default. Importing the size builtins from a
-- module without --sized-types is an option-consistency error.

open import Agda.Builtin.Size
