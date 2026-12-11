-- feature: postulates/postulated built-ins
-- expect: accept
module ch12_postulates.ex09_postulated_builtin where

-- Some built-ins, such as characters, are introduced as a postulate and
-- then given meaning by a BUILTIN pragma, which enables their literals.

postulate Character : Set
{-# BUILTIN CHAR Character #-}

letter : Character
letter = 'a'
