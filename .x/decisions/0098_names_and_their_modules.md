# 0098: A name in a directive takes its module along

## Decision

In `using` and `renaming`, a name stands for the definition of that name and
for the module of that name, if there is one: `using (R)` brings the record
`R` and its module, and `renaming (R to S)` renames both, so the module is
no longer reachable as `R`. `module R` in a directive is the module alone. A
name that is only a module is still not exported as a name.

## Rationale

`open import Relation.Binary.Bundles.Raw using (RawSetoid)` followed by
`open RawSetoid rawSetoid` needs the module. Decision 0080 already made
`hiding (x)` hide both; `using` and `renaming` were left with the name only,
and a renamed record kept its module under the old name, which upstream
reports as not in scope.

## Evidence

A named case in `imports_test` covers `using`, `renaming` with and without
`using ()`, the old name after a renaming, `module R`, and a name that is
only a module. Upstream Agda 2.8.0 agrees on six sources; for the last it
warns and then fails on the use, where this fails on the directive.
