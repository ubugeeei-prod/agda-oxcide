# Project with fields copied by a module application

`Data.Tree.AVL.Indexed` writes `kv .key` where `key` is a field of
`K&_` from `Data.Tree.AVL.Value`, a module with parameters opened with
arguments. Applying a module copies each of its definitions as a function
of the module's arguments, and the copy of a field is not itself a
projection of a record type. agx only read `.π` as a projection when `π`
named a record's own projection, so it took `.key` for an argument and
reported that `K& V` is not a function type. Pinned Agda 2.8.0 accepts the
module.

A postfix `.π` whose name is such a copy is now the copy applied to the
value: `r .π` is `π r`. The copy's own type supplies the module arguments
and the record's parameters, and the value is checked against its
explicit record argument, so a value of another type is still rejected.
Fields reached through the record's own module keep the projection path.

The colocated equations in `records.agda` compute two copied fields of an
applied module and use one in the index of a datatype. Pinned Agda and agx
both check them; both also reject `n .key` for a natural number `n`. At
the pinned revision, the 32 AVL modules move past 57:30 and stop at
`Data.Tree.AVL.Indexed` 204:38 with an unsolved implicit argument.

Running `./x corpus --fixture standard_library --jobs 6` at `0ec6b5e` and
`dc39137` gives the same 758 accepted modules out of 1,187, with every check
completed. The record suite also checks a qualified copy
and its reduction, and rejects using it on a record specialized to another
type. The same two cases agree with pinned Agda.
