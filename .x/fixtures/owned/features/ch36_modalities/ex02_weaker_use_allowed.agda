-- feature: modalities/ordering
-- expect: accept
-- A relevant variable may be used irrelevantly: modalities are ordered.
module ch36_modalities.ex02_weaker_use_allowed where

open import Agda.Builtin.Nat

ignore : @irr Nat → Nat
ignore _ = zero

use : Nat → Nat
use n = ignore n
