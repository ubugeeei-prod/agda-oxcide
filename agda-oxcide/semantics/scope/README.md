# Names in scope

Own namespaces: a persistent map from names to entities with their fixity, plus
nested modules. The entity type is a parameter, so this component does not
depend on the kernel.

Each namespace also indexes the name parts of the operators it binds, so
finding the notations for a token is one lookup, confirmed against the current
bindings because shadowing and removal leave stale index entries. Resolution of
operator applications itself is the generic [`mixfix`](../../../lib/mixfix/README.md)
library; this component supplies the notations in scope.

A name that several constructors share has one fixity for all of them, as in
Agda. A declaration without a fixity contributes nothing; declarations at one
level merge and lose their associativity when they disagree on it;
declarations at different levels leave the name unusable as an operator part,
though it can still be applied by its full name.

The safe model proves that a new binding is found, that a later binding
shadows an earlier one, that binding or removing one name leaves others
unchanged, and that a removed name is unbound. It also
proves that merging fixities has the undeclared fixity as its identity and the
conflict as its zero, and is idempotent and commutative, so the fixity of a
shared name does not depend on the order of imports. Looking a qualified
name up in two modules of one name ignores a module without it, keeps an
ambiguous name ambiguous, treats one definition reached twice as that
definition, and does not depend on which module was bound first. Filtering
and rebinding a scope give the same names and the same operator index as
rebuilding it binding by binding. These models treat a scope as an ordered
list of bindings and the operator index as any per-binding step. The balanced
maps, nested modules, and what `index_parts` computes are covered by executable
cases. None of this is a refinement proof of `scope.ml`.
