# Check the relevance of definitions at their use sites

agx accepted

```agda
postulate .assume-false : (A : Set) → A
absurd : ⊥
absurd = assume-false ⊥
```

because a postulate block dropped the dot of its signatures. Pinned Agda
2.8.0 rejects the use with `DefinitionIsIrrelevant`. A first fix refused
dotted postulates; agx now implements irrelevant definitions instead.

A dotted signature, in a postulate block or not, marks its definition
irrelevant in the session's `irrelevant` table, which imports and applied
modules already carry for irrelevant fields. A reference to an irrelevant
definition that is not a field is accepted only in an irrelevant position
(`e.erasing > 0`) or inside the clauses of an irrelevant definition.
Projections of irrelevant fields keep their existing refusal.

Probes against pinned Agda settled the scope of the clauses. They can use
other irrelevant definitions, also from a `where` block under them, and
recursive calls. They cannot use irrelevant variables relevantly: upstream
resurrects irrelevant variables in a function body only with
`--irrelevant-projections` (`applyModalityToContextFunBody`). agx therefore
tracks the body with its own flag, `irrelevant_body`, separate from the
`erasing` depth that governs variables.

Dotted generalizable variables are refused as unsupported.

The same use-site check is where quantity (`@0`) definitions will be
checked when erasure is implemented.

Fixtures: `owned/irrelevant_definitions.agda` (accepted by both),
`rejected/irrelevance/dotted_axiom.agda` (`DefinitionIsIrrelevant`) and
`rejected/irrelevance/dotted_body.agda` (`VariableIsIrrelevant`). The
feature cases `ch34_irrelevance/ex10` and `ex11` now agree with Agda.
