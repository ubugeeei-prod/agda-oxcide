-- feature: lexical_structure/layout
-- expect: accept
-- note: adapted from the Agda user manual (lexical-structure), MIT license
module ch01_lexical_structure.ex23_passive_layout_blocks where

-- Blocks opened on one line that are indented more than the last block go
-- passive; the `postulate` and `private` blocks remain extensible.

private module M where postulate
          A : Set                 -- module-block goes passive
          B : Set                 -- postulate-block can still be extended
        module N where            -- private-block can still be extended
