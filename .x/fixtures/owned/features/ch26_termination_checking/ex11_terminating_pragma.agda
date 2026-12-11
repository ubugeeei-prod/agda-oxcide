-- feature: termination_checking/terminating_pragma
-- expect: accept
-- TERMINATING switches the check off and trusts the definition, before the
-- signature or before the first clause.
-- note: adapted from the Agda user manual (termination-checking), MIT license
module ch26_termination_checking.ex11_terminating_pragma where

postulate A : Set

{-# TERMINATING #-}
a : A
a = a

b : A
{-# TERMINATING #-}
b = b
