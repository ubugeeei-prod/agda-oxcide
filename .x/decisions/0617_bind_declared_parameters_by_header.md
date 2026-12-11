# Bind a declared type's parameters only by its definition's header

The proof lane found that agx accepted

```agda
data L (A : Set) : Set
data L where
  nil : L A
```

and the same for a record. Pinned Agda 2.8.0 rejects both with NotInScope
`A`. When the definition named fewer parameters than the signature,
`Datatypes.reopen_parameters` bound the rest under the signature's names,
so they were in scope. It also matched written names to parameters by
position, ignoring visibility.

## Decision

`reopen_parameters` follows Agda's `bindParameters`. A written name binds
the next parameter of the same visibility, under that name or under `_`.
A hidden or instance parameter that is not written is bound without a
name. A visible parameter that is not written is an error,
`ExpectedBindingForParameter`, with Agda's text. Parameters that came from
generalizable variables keep their names, as before.

Agda scope checks the whole module before it checks any definition, so it
reports NotInScope for `L A` above. agx checks the header first and
reports ExpectedBindingForParameter. Both reject.

## Evidence

Pinned Agda 2.8.0 and agx agree on the verdicts of 25 probes: omitted visible
parameters, renamed parameters, `_`, omitted and written hidden
parameters, generalized parameters, module parameters, and mutual
blocks. Four rejected fixtures under `owned/rejected/datatypes` and the
cases in `datatypes_test.ml` pin the outcomes. The pinned conformance
shards and the feature cases are unchanged.
