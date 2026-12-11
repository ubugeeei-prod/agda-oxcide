# Declarations that metaprograms generate

The sixth step of reflection support, after
[`0579_macros_and_checker_operations`](0579_macros_and_checker_operations.md)
and [`0596_inserted_lambdas_have_no_index`](0596_inserted_lambdas_have_no_index.md).
`unquoteDecl` and `unquoteDef` were refused, and so were `declareDef`,
`declarePostulate`, `defineFun`, and `freshName`.

## Decision

agx follows Agda 2.8.0's `unquoteTop`, `tcDeclareDef`, `tcDefineFun`, and
the `ToAbstract (QNamed Clause)` translation of
`Agda.Syntax.Translation.ReflectedToAbstract`.

- `unquoteDecl x₁ … xₙ = m` and `unquoteDef x₁ … xₙ = m` check `m` against
  `TC ⊤` in compile-time mode. In `m`, each `xᵢ` stands for its `Name`, as
  Agda's `QuotableName` binding makes it. `unquoteDecl` names must be new;
  `unquoteDef` names must be functions whose signatures wait for clauses,
  or the declaration fails with Agda's
  `Missing type signatures for unquoteDef` text.
- A name of `unquoteDecl` or of `freshName` is a name without a
  definition. agx reserves a global for it. Until `declareDef` or
  `declarePostulate` gives it a type, every operation that would look it up
  is refused, as Agda fails internally on it.
- `declareDef (arg i x) A` checks `A` as a type in the context the
  declaration runs in, as a written signature is, and declares `x` as a
  function waiting for its clauses. A hidden `x` fails with Agda's
  `Cannot declare hidden function` text; an instance is refused.
  `declarePostulate` declares an axiom, which `--safe` rejects with Agda's
  `Cannot postulate x with safe flag`. Declaring a name that has a
  definition fails with Agda's `Multiple definitions of x.`
- `defineFun f cs` translates each reflected clause into a written clause:
  the telescope's names become the pattern variables, made distinct, and the
  reflected patterns become the written patterns. Dot patterns and bodies
  are generated terms: `Parse.Generated` stands for them, and the clause
  compiler checks them where it checks written ones by unquoting the
  reflected term. A variable in such a term is found by Agda's numbering:
  the variables bound inside the term first, then the clause telescope by
  name, then the context of the definition. The clauses are then compiled
  by `Definitions.define_function`, so a generated definition passes the
  same type, coverage, and termination checks as a written one, and its
  mutual group is checked for termination and positivity when it closes.
  A telescope variable that no pattern binds fails with Agda's
  `Missing bindings for telescope variable` text.
- `defineFun` defines only the names of `unquoteDef` and the functions the
  declaration declared. A name that is reserved but not declared fails
  with Agda's `Missing declaration for` text.
- After `m`, each name the declaration told Agda about must be defined:
  a name never declared fails as Agda's `Unbound name` panic does, and a
  declared function without clauses fails with Agda's
  `Missing definition for` text. The names of `unquoteDecl` are then
  declared in scope.

agx refuses declarations inside `catchTC`, whose failure would have to undo
them, and outside `unquoteDecl` and `unquoteDef`, as in a macro. It also
refuses projection patterns, a pattern variable outside the telescope, a
withheld term inside a generated clause, natural-number patterns above 256
as written literal patterns are, and `unquoteDecl data`.

## Evidence

Pinned Agda 2.8.0 accepts the accepted module of `metaprograms_test.ml`
(recursion over constructor patterns, a `freshName` helper, literal, dot,
and absurd patterns, duplicate telescope names, a module parameter, and a
lambda in a body) and the feature cases `ch49/ex11` and `ch49/ex12`. It
rejects `ch49/ex31` (coverage) and `ch49/ex32` (termination) as agx does,
and each rejected case of that test for the same reason as agx: missing
coverage, failed termination, an ill-typed body, a wrong equation about a
generated function, a missing definition, an unbound name, a hidden
declaration, an unbound telescope variable, an ill-typed declared type,
swapped de Bruijn indices, a missing declaration, a clashing declaration,
a missing `unquoteDef` signature, and a postulate under `--safe`, as well
as `ch49/ex14` and `ch49/ex19`. `ch49/ex13`, a generated datatype, stays
refused.
