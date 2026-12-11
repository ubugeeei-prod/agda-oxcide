-- feature: recordtypes/inductive records
-- expect: accept
-- note: Agda 2.8.0 reports a warning about the redundant directive and accepts the module.
module ch09_recordtypes.ex31_redundant_patterndirective_warning where

-- If `eta-equality` is declared explicitly, a `pattern` directive is
-- redundant and Agda only warns about it.

open import Agda.Builtin.List

record Rose : Set where
  inductive
  eta-equality
  pattern
  field children : List Rose
