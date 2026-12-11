{-# OPTIONS -Werror #-}
-- feature: syntax_declarations/restrictions
-- expect: reject
-- agda-error: The following names are not declared in the same scope as their
module ch15_syntaxdeclarations.ex11_reject_unknown_notation_name where

-- A syntax declaration for a name not declared in the same scope is
-- ignored with a warning, which `-Werror` makes fatal.

syntax ghost x = x !
