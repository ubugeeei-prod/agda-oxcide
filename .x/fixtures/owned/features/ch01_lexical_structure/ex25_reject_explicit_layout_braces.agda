-- feature: lexical_structure/layout
-- expect: reject
-- agda-error: :<ERROR>  Set ; B : Set }
module ch01_lexical_structure.ex25_reject_explicit_layout_braces where

-- Layout is mandatory: unlike Haskell, explicit `{`, `;`, and `}` cannot
-- replace the indentation of a layout block.

postulate { A : Set ; B : Set }
