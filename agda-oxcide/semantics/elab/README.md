# Elaboration

Turn concrete syntax into checked kernel terms. Elaboration resolves names and
mixfix operators, infers implicit arguments, compiles clauses to case trees,
and publishes a definition only after every check for it has passed.

## Expressions

Checking is bidirectional. Hidden arguments are inserted as metavariables when
a function with hidden parameters is applied, and hidden lambdas are inserted
when the expected type has a hidden domain. An inserted metavariable remembers
the type its position requires; once solved, the type of the solution must
agree, which is what determines universe levels. Constructors take their
parameters from the expected datatype, so overloaded constructor names resolve
by type.

## Irrelevance

A binder written with a dot, `.(x : A)` or `.A → B`, and a record field
declared `.f : A`, are irrelevant. An irrelevant argument is checked like any
other and then replaced by one canonical value, so all irrelevant arguments are
convertible without the kernel knowing about relevance. An irrelevant variable,
and the projection of an irrelevant field, can only be used inside another
irrelevant argument. Clauses cannot match on an irrelevant argument.

## Clauses

A definition's clauses are elaborated together into one case tree. Patterns are
constraints of a pattern against a slot. The first clause decides the next
step: split a variable that a constructor pattern constrains, introduce the
next argument, or finish with that clause's right-hand side. A split unifies
the datatype's indices with each constructor's; a conflict rules the
constructor out, a solution refines the context, and an undecidable equation is
an error. A case that no clause covers is accepted only when a variable there
has no possible constructor. Clauses that no case reaches are rejected, because
they were not checked. With `--without-K`, reflexive index equations are not
eliminated.

Refinement never rewrites terms. A split or a solved index gives a slot a
definition and re-evaluates the values that mention it, so a leaf's body is a
term over every slot the tree bound.

`with` and `rewrite` move the rest of a clause into an auxiliary function. The
abstracted value is replaced in the goal and in the types of the clause's own
variables; variables it depends on come first, the rest follow it. The
generated type is checked again by a small checker for kernel terms before it
is used. With-clauses are clauses of the auxiliary function, matched against
the parent's arguments, so ellipses and repeated patterns need no special
case. `where` blocks, `let`, and pattern-matching lambdas are definitions
lifted over the whole context.

## Declarations

Signatures, postulates (outside `--safe`), datatypes with parameters and
indices, records with constructors, fields and eta, nested and parameterized
modules, imports with `using`/`hiding`/`renaming`/`public`, `private`,
`mutual`, fixities, generalizable variables, and the `BUILTIN` and `OPTIONS`
pragmas the embedded library uses.

A datatype must be strictly positive and its constructors must fit its
universe. A group of functions must pass size-change termination checking over
structural orderings before anything else may depend on it. Missing
definitions, duplicate definitions, unsolved metavariables, unsolved
constraints, and goals are errors.

## Not implemented

Instance arguments, module application, pattern synonyms, `abstract` and
`opaque`, coinduction and copatterns, sized types, declarations after record
fields, record updates, string and character literals, non-natural literal
patterns, reflection, rewriting rules, and cubical features. Each is an
explicit error. Known gaps against Agda that are *not* errors yet: injectivity
of indexed constructors is not restricted under `--without-K`, and the sorts
of datatype indices are not checked against the datatype's sort.

The safe model proves laws of the comparison algebra that termination checking
composes. It does not prove the size-change principle or that this elaborator
is sound or complete for Agda.
