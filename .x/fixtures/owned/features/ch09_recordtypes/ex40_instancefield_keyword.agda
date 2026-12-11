-- feature: recordtypes/instance fields
-- expect: accept
-- note: adapted from the Agda user manual (record-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch09_recordtypes.ex40_instancefield_keyword where

-- `field instance p : P` makes the projection a top-level instance
-- `{{Q}} → P` instead of an instance argument of the constructor.

postulate
  P : Set

record Q : Set where
  field instance p : P
open Q {{...}}

use : {{Q}} → P
use = p
