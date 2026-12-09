# Mixfix operators

Split operator names into holes and name parts, and resolve a flat sequence of
atoms into applications by precedence climbing. The library is generic in the
atom type and knows nothing about names in scope: the caller says which tokens
are name parts and which operators each may belong to.

Application binds tighter than every operator. Inner holes accept any
expression. The outer holes of an infix operator follow its level and
associativity: the right operand of a right-associative operator admits the
same level, every other operand needs a strictly tighter one. A prefix operator
takes an operand at its own level. Closed operators are atoms of applications.

Candidates that share a first part are tried longest first. While an operator
waits for its next name part, a token with that spelling ends the current hole
even when it could also continue the hole as an operator of its own; if that
choice fails, the other is tried. Backtracking is bounded by a step budget, and
exceeding it is `Resource_exhausted`, distinct from a parse error.

An operand at the operator's own level is admitted only on the side its
associativity names, so a chain of non-associative operators and a chain that
mixes left and right at one level do not parse. Operator sections are not
resolved.

The safe model proves how many holes a name has and which operands a level
admits. It does not model backtracking or floating-point levels.
