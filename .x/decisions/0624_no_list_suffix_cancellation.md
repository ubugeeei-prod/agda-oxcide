# Remove the list suffix cancellation

[0335](0335_recover_suffix_under_a_blocked_prefix.md) added
`recover_blocked_suffix`: once the ordinary equations had settled, two
calls of one function stuck on the same missing clauses, with equal fixed
arguments, solved `append xs a = append xs b` by `a = b` when the function
copied a list prefix. [0585](0585_no_enumerated_or_recursive_input_guess.md)
left open whether upstream makes the same inference.

## What Agda does

Upstream makes no cancellation. While a function of the mutual block has
no clauses, a call stuck on them is neutral, and `compareAtom` compares two
calls of one head by `compareElims`, argument by argument, skipping
`Nonvariant` arguments. For `∈-∃++` this equates the two suffixes, because
the suffix is an argument of both calls.

[0597](0597_calls_stuck_on_other_missing_clauses.md) made agx do the same
for calls stuck on any function's missing clauses: `Unify.unify` sends two
such calls of one head to `unify_stuck_spines`, which decides the equation
without postponing it. The pair that `recover_blocked_suffix` looked for
therefore never stays postponed. A retry decides it first, and the
argument comparison already gives `a = b`.

## Decision

Remove `recover_blocked_suffix`, its `copies_list_prefix` check, and the
`suffix-cancellation` lemma in `unify.agda` that justified it. No program
reaches it, so no repro can show it accepting something Agda rejects. The
`metas` test of 0335 keeps its three programs. agx accepts the
suffix-preserving `append` and rejects the variants that ignore or swap
the suffix, as pinned Agda 2.8.0 does.

## Evidence

- A debug print on a successful recovery never fired in the `metas` tests,
  `Data.List.Membership.Setoid.Properties`, or
  `Data.List.Relation.Binary.Pointwise`.
- The `unify` and `metas` tests pass without it.
