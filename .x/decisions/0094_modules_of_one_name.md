# 0094: Modules of one name stand side by side

## Decision

Binding a module under a name that already names a module, by opening a
module that contains one or by importing a file under that name, joins the
two: a qualified name is looked up in both. A name that both bind is kept
when the two bindings are one — the same definition, or constructors, which
are overloaded anyway — and is dropped otherwise, so that using it is an
error. Declaring a module still replaces what the name meant before.

## Rationale

`open import Relation.Nullary.Reflects as Reflects hiding (recompute)` and
then `Reflects.recompute`: the file is named as the datatype it declares, and
opening it brought the datatype's own module `Reflects` into scope, which
replaced the name for the file. Upstream lets several modules share a name
and reports a name as ambiguous only when more than one of them has it.
Dropping such a name gives "not in scope" where upstream says "ambiguous":
both reject.

## Evidence

A named case in `scope_test` joins two modules: names of either, a binding
both have, an operator's parts, a name they bind differently, and nested
modules. A named case in `imports_test` imports a file under the name of its
datatype and two files under one name. Upstream Agda 2.8.0 agrees on the four
sources.

`scope.agda` proves that the lookup in two modules has the absent name as its
identity, keeps an ambiguous name ambiguous, gives a definition reached twice
once, and does not depend on which module was bound first.
