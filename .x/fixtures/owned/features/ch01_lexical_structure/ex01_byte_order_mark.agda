-- feature: lexical_structure/encoding
-- expect: accept
module ch01_lexical_structure.ex01_byte_order_mark where

-- This file starts with a UTF-8 byte order mark (EF BB BF), which Agda
-- ignores at the beginning of a file.

postulate
  Marked : Set
