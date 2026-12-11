{-# OPTIONS --rewriting #-}
-- feature: rewriting/importing
-- expect: accept
-- An intermediate module that imports the rules (without re-exporting
-- any names).
module ch40_rewriting.ex15_rules_reexported where

import ch40_rewriting.ex14_rules_helper
