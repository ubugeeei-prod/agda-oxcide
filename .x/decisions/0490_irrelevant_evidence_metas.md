# Omitted irrelevant arguments need evidence

agx filled an omitted hidden irrelevant argument with the erased constant
and asked for nothing else. That proved the empty type under `--safe`:

```agda
f : .{p : ⊥} → ⊥
f {()}

boom : ⊥
boom = f
```

Pinned Agda 2.8.0 rejects `boom` with `UnsolvedMetaVariables`. It inserts a
metavariable for the omitted argument like for any hidden argument, and
irrelevance only means that conversion ignores its value. An irrelevant
argument erases its value, but its existence still needs evidence. The
same gap let a metavariable of a record type with an irrelevant field of
type `⊥` be solved by the record's constructor, and an omitted hidden
irrelevant field in a record expression be erased without evidence.

`Metas.irrelevant_meta` now makes these arguments `erased ?m`. The
metavariable is an obligation of the argument's type, created in an
irrelevant position and marked as an irrelevant goal, so conversion can
solve it from erased evidence it meets (`reuse_erased_evidence`). If
nothing solves it, checking fails with the usual unsolved metavariable
error. Hidden-argument insertion (`insert_hidden`, `plan`,
`apply_with_instances`), record-type metavariables solved by eta, and
omitted irrelevant fields of record expressions use it. Irrelevant
instance arguments already required evidence through instance search.

Fixtures, each rejected by the oracle with `UnsolvedMetaVariables`:
`rejected/irrelevance/hidden_evidence.agda`, `unsolved_box.agda`, and
`absent_member.agda`.
