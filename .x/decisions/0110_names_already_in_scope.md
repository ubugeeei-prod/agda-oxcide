# 0110: A declaration cannot take a name that is already in scope

## Decision

A declaration is refused when the name it declares already stands for
something where the declaration is written. It does not matter how the name
got there: declared earlier in the same module, in a module or a clause
around it, or brought in by opening a module. This holds for functions,
postulates, datatypes, records, constructors, fields, pattern synonyms, and
variables for generalization, and in a `where` block as at the top of a
file.

Two kinds of name may be shared. A constructor may take the name of other
constructors, and a field the name of other fields. A `let` may shadow any
name but one that the same `let` declared. A name that is only reachable
through a module, as `M.x`, is not in the way, and neither is a name whose
block has ended.

A field also cannot take the name of a variable bound around it, a
parameter of its record among them, and two fields of one record cannot
share a name.

## Rationale

Until now only a second declaration in the same block was refused, and a
nested block could reuse a name of an outer one. Upstream refuses all of
these with `ClashingDefinition`: its scope checker resolves the name before
binding it and accepts only an unknown name, a constructor over
constructors, a field over fields, and a pattern synonym over pattern
synonyms. Accepting more here meant accepting programs that upstream
rejects, and resolving their later uses to the inner definition where
upstream never gets that far.

Pattern synonyms that share a name are refused here. Upstream admits them
and then requires that every use is unambiguous or that they stand for the
same pattern; a scope here holds one meaning per name, so admitting them
would resolve uses that upstream reports as ambiguous.

## Evidence

Upstream Agda 2.8.0 and agx agree on thirty-three sources: a `where` block,
a nested module with and without parameters, a datatype, a constructor, a
field, a record parameter, a pattern synonym, a variable for
generalization, a private module that is opened, a `let`, binders, shared
constructors, shared fields, and names reachable only through a module.

No module of the standard library fixture is refused by the rule: of 1,187
modules none fails with it, and the 150 that checked before still do.

Named cases in `session_test` and `records_test` cover each kind of
declaration and each way a name comes into scope. `session.agda` states the
rule on a lookup result and proves that a free name is admitted, that
outside a `let` a name in scope is admitted exactly when it is shared, that
a definition neither takes nor gives up a name, that sharing is symmetric
and only between names of one kind, and that inside a `let` only the `let`'s
own names are in the way.

## Open questions

- `let f = 1 ; f = 2 in f`, which upstream accepts, is read as two clauses
  of one function and refused.
- Pattern synonyms that share a name.
- A name that two opened modules both bring in is not ambiguous here; the
  later one is used.
