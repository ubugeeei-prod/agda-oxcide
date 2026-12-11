# Resolve mixfix patterns in lambdas

Agda gives a pattern lambda a fresh function name and scope-checks its
clauses as ordinary left-hand sides. This lets a closed constructor
notation such as `⌞_⌟` form one operand, even alongside other patterns.
Open prefix and infix constructor applications require parentheses.
[Pinned Agda lambda elaboration](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/full/Agda/Syntax/Translation/ConcreteToAbstract.hs#L787-L823)
· [Pinned Agda left-hand side classification](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/full/Agda/Syntax/Concrete/Operators.hs#L620-L708)

The elaborator prepends an inert atom to the flat lambda patterns and
uses the shared mixfix resolver. A reading must be an application of that
head. Its operator names come from constructors and pattern synonyms in
scope. Parentheses, explicit and hidden operands, and qualified delimiters
reach the existing pattern elaborator. A second valid reading of a name
that doubles as an operator part produces an ambiguity diagnostic.
A qualified name can still begin a constructor notation when its
standalone binding is a function. Such a binding cannot bind a variable.
The ordinary clause checker still checks constructor arity and coverage.

The search charges elaboration fuel for the source atoms and filtering
their constructor notations. The existing cap allows up to four dual
occurrences, with at most sixteen classifications including the primary one.
The mixfix resolver also bounds its own search. A five-dual test observes
the checker's resource diagnostic, with CLI exit status 3.

Both Agda 2.8.0 and agx check the pinned `Categories.Morphism.IsoEquiv`
at `02be9337ad5bf0dedae84cefd58b11f25b18855a`. The native checker
previously stopped at 72:21 and now reports 113 checked definitions. The
same change lets agx check `Categories.Object.Initial`, which imports
`IsoEquiv`. The minimized cases compare braced and layout lambdas, bare
and grouped constructors, qualified names, ambiguous readings,
pattern synonyms, and ordinary function name parts used as binders.
The safe Agda witness states computation with two consecutive constructor
patterns and a named hidden operand. Native compiler refinement remains
open.

[Paired release controls and counters](../bench/history/2026_12_11_mixfix_lambda/README.md)
