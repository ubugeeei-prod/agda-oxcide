# Tactic arguments

The fourth step of reflection support, after
[`0541_run_metaprograms`](0541_run_metaprograms.md). `@(tactic t)` was a
syntax error, which blocked the agda2hs Prelude (`Haskell/Prelude.agda:98`)
and the tactic cases of the owned chapters.

## Decision

agx follows Agda 2.8.0's `Implicit.implicitNamedArgs`,
`Rules.Term.checkTacticAttribute` and `unquoteTactic`, the scope checker's
`scopeCheckTactic`, and the coverage checker's `inferMissingClause`.

- The parser reads `@0`, `@erased`, and `@(tactic t)` in any order before
  the names of a typed binding, a lambda's hidden binders, or a field. A
  second tactic attribute and a tactic on a clause are syntax errors.
- A tactic on an explicit or instance binder is ignored with Agda's
  `UselessTactic` warning, as the scope checker does. This decides the
  warning, which was refused before.
- A function type's hidden binder checks its tactic against `Term → TC ⊤` in
  the context of the binder, before the domain. The core binder carries it
  as a term scoped like the domain; in a `VPi` it is a term in the
  environment of the codomain's closure. Read-back and the renaming of
  metavariable solutions quote it with the domain, and the term traversals
  that shift or substitute (generalization, with-abstraction, the termination
  checker, module application) carry it along. Free-variable tests count
  it, as Agda's do. Conversion ignores it. A context keeps no tactic, so
  a type closed over the context, such as a metavariable's, has none.
- A field's tactic becomes the tactic of that binder in the constructor's
  type, as Agda's `makeBinding` does.
- An omitted hidden argument with a tactic is a new metavariable, and the
  tactic runs on it at once, under the argument's quantity, as in
  `implicitNamedArgs`. A record expression that omits such a field does the
  same; Agda 2.8.0 runs the tactic there too. A definition by copatterns
  that has no clause for such a field gets the solution of its tactic,
  found after the given fields are defined, so that the tactic can see
  them, as `inferMissingClause` does.
- A lambda's or a datatype's, record's, or module's hidden binder with a
  tactic is Agda's `TacticAttributeNotAllowed` error.
- agx refuses a tactic on an irrelevant argument, and a tactic attribute on
  a declaration other than a field, as unsupported. Agda accepts both.

The interpreter of `0541` gains what the agda2hs tactic `absurd` needs:

- `getContext`, Agda's `tcGetContext`: the context's variables, innermost
  first, each with its name, visibility, relevance, and quantity. agx
  withholds the types. Agda reflects the unreduced term it holds for each,
  such as `IsJust Nothing`, while agx holds evaluated types, such as `⊥`.
  A withheld type is a stand-in that no computation can take apart. Once
  one is handed out, a computation that is not canonical, or that shows a
  term in an error, is refused rather than rejected. The agda2hs tactic
  only counts the entries, so it runs exactly as in Agda.
- Agda numbers only the variables of a clause. agx also gives a slot to an
  argument that a constructor pattern takes apart; that slot evaluates to
  the pattern's value. `quoteTerm`, `getContext`, and the unquoting of
  `var` now skip such slots. Before, `quoteTerm y` in `h y zero = …` gave
  `var 1 []`, where Agda gives `var 0 []`. `quoteTerm` of such a slot
  itself, as `n` in `g n@zero = quoteTerm n`, is refused: Agda reflects the
  pattern, `con (quote zero) []`, and agx has only its value, the literal
  `0`.
- `pat-lam` with a single absurd clause of a single absurd pattern, and no
  arguments, unquotes to `λ ()` (or its hidden or instance form). It is
  checked as the written lambda `λ { () }`: it waits for its domain when
  that is unknown, as Agda postpones it. Other pattern-matching lambdas
  stay refused.
- `catchTC` checks, inside the trial, the types of the solutions its
  computation found and the lambdas they let it check. Agda does both at
  once; agx defers them, and without this a failure would escape the catch.
- A computation, or a reflected value, that waits for an unsolved
  metavariable is refused as unsupported instead of rejected. Agda
  postpones it.

`quoteTC` stays refused. Agda quotes its argument as the unreduced term:
`quoteTC (2 + 3)` gives `def (quote _+_) …`. agx's interpreter works on
evaluated values and would give `lit (nat 5)`, accepting programs that
Agda rejects.

`--safe` is unaffected: a tactic only proposes a solution, which the
ordinary checker checks.

## Evidence

Pinned Agda 2.8.0 accepts the module of `metaprograms_test.ml` that covers
defaults, earlier arguments in a tactic, given arguments, an ignored tactic
on an explicit binder, field tactics in constructor applications, record
expressions and copattern definitions, `getContext` with defined slots,
and the agda2hs `absurd` tactic on `fromJust` and an erased empty
argument. It rejects the same failures. A tactic that inspects a context
type is refused. The refusals and errors were
compared one by one, including the positions of
`TacticAttributeNotAllowed`.

In the owned chapters, agx now accepts `ch05/ex16_unnamed_implicit_argument`
(the hidden arrow `{A} → B`, which agx now reads) and
`ch05/ex18_tacticargument`, and rejects
`ch05/ex20_reject_failing_tacticargument` as Agda does.
`ch05/ex19` and `ch49/ex10` now stop at `quoteTC`.

An omitted erased hidden argument is now a metavariable of the erased
context, as the application planner already made it. So agx accepts
`works` in Agda's `test/Fail/Issue5058.agda` and reports only `fails`, as
Agda does.
