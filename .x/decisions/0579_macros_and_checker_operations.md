# Macros and the TC operations that read the checker

The fifth step of reflection support, after
[`0564_tactic_arguments`](0564_tactic_arguments.md). `macro` blocks were
refused, and the interpreter refused every TC operation except the monad,
`unify`, `typeError`, `catchTC`, and `getContext`.

## Decision

### Macros

agx follows Agda 2.8.0's `checkMacroType` and the macro case of
`Rules.Application.checkApplication`.

- A `macro` block holds functions only. agx refuses any other declaration
  in it. Each function it declares is a macro. Its type must end in
  `Term → TC ⊤`, or the block fails with Agda's
  `MacroResultTypeMismatch` text.
- `m a₁ … aₙ` is `unquote (m a₁' … aₖ')` applied to `aₖ₊₁ … aₙ`. The first
  `k` arguments fill the macro's telescope without its last binder, the
  hole. Hidden binders that no argument names are skipped, as in
  `insertImplicit`. An argument whose domain is written `Term` becomes
  `quoteTerm aᵢ`, one whose domain is written `Name` becomes `quote aᵢ`,
  and the others stay as written. The test is on the domain as written,
  as Agda's `unEl t == tTerm` is.
- Checked against a type and with no arguments left, the hole has that
  type. Otherwise the hole's type is a new metavariable and the remaining
  arguments are applied to it. That application is checked against the
  type before the tactic runs, as Agda checks `unquote v a b` against it.
  agx first left it unchecked, and accepted `x : Nat; x = id "s"` for the
  identity macro `id`, which Agda rejects with `String != Nat`
  (`ch49/ex29_extra_arguments_meet_the_type`). A hidden function type is
  met by inserting a hidden lambda first, as for any other expression.
- A recursive call in a macro's own clauses runs the macro before it has
  clauses. The computation is stuck, which Agda reports as a non-canonical
  computation. agx gives the same error.

### Withheld reflections

Agda reflects the terms its checker holds: the unreduced type of a
metavariable, the unreduced argument of `quoteTC`, a type as written in a
signature, and so on. agx holds evaluated values, and the evaluated form
of a term need not be the reflection Agda gives. `quoteTC (2 + 3)` is
`def (quote _+_) …` in Agda, but `2 + 3` is the value `5` in agx.
`suc zero` is a constructor application in Agda and the literal `1` in agx.

So a reflection that agx cannot build exactly is withheld. It is a
stand-in: the erased value applied to a key, which no computation can take
apart. Unquoted, it is the value that it stands for, so it can be passed
back to `unify`, `checkType`, `declareDef`, and the rest. This is exact
because Agda's unreduced term and agx's value are definitionally equal.
Once a computation has a withheld reflection, agx refuses, rather than
rejects, any computation that is not canonical. agx also refuses an error
message that shows a term. `quoteTC` of a value that holds a stand-in is
refused. Like any reflected term, a stand-in is read by de Bruijn index in
the context where it is unquoted, so one made under `extendContext` and
unquoted outside it can name a different variable or none, as in Agda.

| Operation | Result |
| --- | --- |
| `inferType t` | withheld: Agda's `inferExpr` type |
| `checkType t A` | withheld: the elaborated term |
| `normalise t`, `reduce t` | withheld |
| `quoteTC v` | withheld; refused when `v` holds a stand-in |
| `unquoteTC t` | the value of `t` checked against `A`, as in Agda |
| `getType f` | withheld: the type with the context's module parameters supplied |
| `getContext` | names and argument information exactly; types withheld |
| `getDefinition f` | exact for datatypes, records (constructor and fields with their argument information), constructors, postulates, and primitives; a function's clauses are withheld |
| `extendContext s a m` | runs `m` with the new variable; a result that mentions it fails with Agda's text |
| `inContext Γ m` | runs `m` in the context where the computation started, extended by `Γ` |
| `withNormalisation b m`, `askNormalisation` | the setting, which only `askNormalisation` can observe, because every result it affects is withheld |
| `isMacro f` | exact |
| `debugPrint` | does nothing; Agda prints only under verbosity |

`declareDef`, `defineFun`, `freshName`, and `declarePostulate` run in
`unquoteDecl` and `unquoteDef` since
[`0602_generated_declarations`](0602_generated_declarations.md). The
remaining operations stay refused.

## Evidence

Pinned Agda 2.8.0 accepts the module of `metaprograms_test.ml` that covers
each operation above, macros with quoted and hidden arguments, a macro
that inspects its hole with `inferType`, and the `quoteTC`/`unquoteTC`
round trip. Agda rejects the escaping variable, the macro of the wrong
type, the ill-typed `inferType`, and the macro against a function type, as
agx does. Agda accepts the program that matches on `inferType`'s result,
and agx refuses it.

In the owned chapters, agx now accepts `ch49/ex05`, `ex06`, `ex10`, and
`ex20` and `ch05/ex19`. It rejects `ch49/ex07` and `ex17` with Agda's
errors at Agda's positions. `ch49/ex15` is refused at `quoteTC` of a
normalised term.

The [normal-form quotation follow-up](0593_reflect_tc_normal_forms.md)
exposes supported normalised results and makes `ch49/ex15` pass.
