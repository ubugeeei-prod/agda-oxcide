# Names in scope

Own namespaces: a persistent map from names to entities with their fixity, plus
nested modules. The entity type is a parameter, so this component does not
depend on the kernel.

Each namespace also indexes the name parts of the operators it binds, so
finding the notations for a token is one lookup, confirmed against the current
bindings because shadowing and removal leave stale index entries. Resolution of
operator applications itself is the generic [`mixfix`](../../../lib/mixfix/README.md)
library; this component supplies the notations in scope.

The safe model proves that a new binding is found, that a later binding
shadows an earlier one, that binding or removing one name leaves others
unchanged, and that a removed name is unbound. It models a scope as a list of
bindings; nested modules and the operator index are covered by executable
cases.
