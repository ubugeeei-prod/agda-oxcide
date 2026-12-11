# Rewrite rules that preserve types

agx refuses `--rewriting`, and the rewriting lane is implementing it. This
record states which of Agda's checks on a `REWRITE` rule make rewriting
preserve types without a confluence check, and proves it for a model. The
model is the specification the implementation can be tied to when it lands.

## What Agda 2.8.0 checks

`{-# REWRITE q #-}` with `q : Γ → lhs ≡ rhs` adds the rule `lhs ↦ rhs`.
Agda checks it once (`checkRewriteRule` in `Agda.TypeChecking.Rewriting`).
Afterwards it rewrites any stuck application of the rule's head symbol that
matches `lhs`, without checking types again. An illegal rule is a warning,
and the rule is left out. Pinned Agda 2.8.0:

- warns `RewriteVariablesNotBoundByLHS` for `unbound : (x : Nat) (y : Bool)
  → k x ≡ g y` and ignores the rule;
- warns `RewriteLHSNotDefinitionOrConstructor` for `everything : (x : Nat)
  → x ≡ zero` and ignores the rule;
- accepts the non-linear `diagonal : (x : Nat) → p x x ≡ x` and checks
  `p 3 3 ≡ 3` by `refl`. It compares the two bindings of `x` by conversion.

Confluence is checked only under `--confluence-check` or
`--local-confluence-check`, which agx refuses.

## What is proved

[`rewriting.agda`](../../agda-oxcide/semantics/elab/rewriting.agda) models
first-order terms over a many-sorted signature: a variable, or a symbol
applied to arguments of the sorts the signature gives it. A `Rule` has a
telescope, a head symbol applied to argument patterns as its left-hand side,
and a right-hand side. `Legal` is what adding the rule checks: both sides
have the sort of the head's result, as the rule's type `lhs ≡ rhs` requires,
and every variable of the telescope occurs in the left-hand side. A step
`_⟶_` rewrites an instance of a legal rule's left-hand side anywhere in a
term.

- `substitution`: a substitution that gives each variable a term of its
  sort preserves sorts.
- `occurrence`: in an instance of a term at the term's sort, each variable
  that occurs in the term receives a value of the variable's sort, because
  below a symbol the signature fixes the sort of each argument.
- `instance-preserved` and `preserve`: rewriting by a legal rule, at any
  position, keeps a term's sort (subject reduction).
- `match-sound`: matching a linear left-hand side against a term by syntax,
  uniting the bindings of the arguments, finds an instance. Any substitution
  that agrees with the bindings turns the pattern into the term.

Each condition is needed (`Conditions` and `NonLinear`):

- Binding: the rule `k x ↦ g y` over `x : 0, y : 1` has both sides of sort
  0, but `y` does not occur on the left. Rewriting `k c` with `y := c` gives
  `g c`, which has no sort (`unbound-result-untyped`).
- Head symbol: the rule `x ↦ c` over `x : 0` binds its variable, but its
  left-hand side matches the term `d` of sort 1, which would become `c`, of
  sort 0 (`variable-result-untyped`).
- Linearity, for matching by union: matching `p x x` against `p c (k c)`
  keeps `x := c`, and the substitution that agrees with it gives `p c c`,
  not the term (`not-an-instance`). A matcher for non-linear patterns must
  compare the bindings, as Agda does.

## Scope

This is a specification proof about a model, not a refinement proof. There
is no implementation on `main` to refine yet. The model omits the following:

- dependent types: the sorts are fixed by the signature, not computed;
- binders and higher-order patterns, eta, and projections;
- matching a non-linear left-hand side by conversion;
- confluence and termination of rewriting;
- Agda's other checks: the left-hand side does not reduce, the head is not
  a type constructor, an inlined or projection-like function, and the rule
  has no unsolved metavariables. These protect confluence with the existing
  reduction, matching by head symbol, or later checking. They do not affect
  type preservation in the model.

`./x check --full` checks a proof that sits beside an implementation file.
This file has no `rewriting.ml` yet, so the full check does not run it.
Pinned Agda 2.8.0 and agx at this commit both accept it with `--safe
--without-K`. When `rewriting.ml` lands, the full check runs this file. The
rule check of that file should then be tied to `Legal`: refuse or warn
exactly where `Legal` fails, and match only linear left-hand sides by union.
