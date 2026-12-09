# Names and operators

Own namespaces and mixfix operator resolution. A namespace is a persistent map
from names to entities with their fixity, plus nested modules. The entity type
is a parameter, so this component does not depend on the kernel.

An operator name such as `if_then_else_` splits at its underscores into name
parts and holes. Each namespace indexes the parts of the operators it binds, so
finding the notations for a token is a lookup confirmed against the current
bindings.

`resolve` parses a sequence of atoms by precedence climbing. Application binds
tighter than every operator. Inner holes accept any expression; the outer holes
of an infix operator follow its level and associativity. Closed operators are
atoms of applications. Candidates that share a first part are tried longest
first. The caller classifies tokens: a name that is bound is always an atom,
never an operator part.

Not enforced yet: chains of non-associative operators and mixed associativity
at one level are grouped to the left rather than rejected. Operator sections
are not parsed.

The safe model states when an operand is admitted to the right of an infix
operator. It does not model backtracking or floating-point levels.
