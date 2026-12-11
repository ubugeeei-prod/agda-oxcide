-- feature: lexical_structure/layout
-- expect: accept
-- note: adapted from the Agda user manual (lexical-structure), MIT license
module ch01_lexical_structure.ex26_top_level_not_indented where
NotIndented : Set₁
NotIndented = Set

-- The contents of the top-level module need not be indented: the
-- declarations above start in column 1, right after the `where`.
