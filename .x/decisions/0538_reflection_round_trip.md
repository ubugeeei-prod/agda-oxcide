# Quote after unquote is the identity on reflected terms

The reflection lane is building quotation and unquotation.
[`0530_quote_term`](0530_quote_term.md) reflects a checked term after
eta-contracting its lambdas from the inside out. This record states the
round-trip property that unquote must preserve, and what remains to be
checked when `unquote` and `unquoteDecl` land.

## What is proved

The `reflect` section of
[`quotation.agda`](../../agda-oxcide/semantics/elab/quotation.agda)
extends the de Bruijn model of 0530. `reflect` contracts every lambda from
the inside out, as `eta_contract` in `quotation.ml` does. The model takes
unquoting to embed a reflected term back into the core syntax unchanged.

- `reflect-short`: every reflected term is `Short`: each of its lambdas
  is `Kept`, so its body does not apply a function to the bound variable
  without using that variable elsewhere.
- `short-fixed`: reflection fixes every short term.
- `reflect-idempotent`: `reflect (reflect t) ≡ reflect t`. Since unquote
  is the embedding, quoting an unquoted reflection gives the same
  reflection. Quote after unquote is the identity on the fragment that
  quotation produces.
- `occurs-lower` and `kept-lower`: lowering a binder keeps the
  occurrences of the variables below it, so it keeps lambdas kept. These
  are the facts that make a contraction's result short.

The other direction, unquote after quote, is the identity only up to eta.
`contract-eta` of 0530 covers one contraction.

## Scope

This is a specification proof about the model, not a refinement of
`quotation.ml`. The model omits:

- the projection exception of `eta_contract`, which keeps `λ x → f x`
  when the body is a projection of a record variable;
- Pi types, sorts, literals, and binder information;
- the elision of module parameters and of constructor parameters, which
  makes quoting lossy outside the defining module;
- `unquote` itself. agx has no `unquote` or `unquoteDecl` at this commit.

The task also asks that unquoted definitions pass the same checks as
source definitions. That is a property of the implementation: an
unquoted declaration must go through the same elaboration entry points
(coverage, termination, positivity, and `--safe`). It needs a conformance
test, not a model, once `unquoteDecl` lands. The test should include an
unquoted definition that the termination checker rejects.

## Conformance after `unquote` landed

`unquote` landed with [record 0541](0541_run_metaprograms.md), so
`metaprograms_test.ml` now checks the round trip ("should quote what it
unquotes as pinned Agda does"). It unquotes a variable, an application of a
bound function, and a call with a literal under binders, quotes them back,
and compares the results with quoting the written terms. It also checks the
eta-contracted reflection `con (quote suc) []` of `λ n → suc n`. Pinned
Agda 2.8.0 accepts the same module. The unquoted-definition termination
case this record asked for is "should check termination through the terms
that tactics build".

Two divergences remain:

- agx unquotes the reflected constructors `con (quote zero) []` and
  `con (quote suc) […]` as Nat literals, so `quoteTerm (unquote (give
  (quoteTerm (suc (suc zero)))))` is `lit (nat 2)` in agx but the
  constructor form in Agda. agx therefore accepts `… ≡ lit (nat 2)` by
  `refl`, which Agda rejects: a wrong acceptance, reported to the main
  lane. The model assumes unquote is the embedding, which this breaks.
- agx refuses to unquote a `lam` whose function type is not yet known,
  which Agda accepts. This is a refusal, not a wrong verdict.

`unquoteDecl` has not landed yet.
