-- feature: cubical/option
-- expect: reject
-- agda-error: Importing module Agda.Builtin.Cubical.Path using the
module ch45_cubical.ex08_paths_need_cubical where

-- The cubical builtins are available only to modules that use a cubical
-- mode.

open import Agda.Builtin.Cubical.Path
