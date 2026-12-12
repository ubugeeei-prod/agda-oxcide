# Trailing erased instance arguments

Compare `df483268` with the [instance resolution fix](../../../decisions/0769_erased_instance_arguments.md)
using OxCaml 5.4.0+ox, the Dune development profile and Darwin arm64.
Use `--erasure` and import the builtin naturals (renaming Nat to ℕ) and
booleans. Define the family and reader once, then repeat the final two
lines with suffixes 0 through 191.

```agda
P : ℕ → Set
P zero = Bool
P (suc _) = ℕ
read : (n : ℕ) → @0 ⦃ P n ⦄ → ℕ
read n = n
copy0 : (n : ℕ) → ⦃ P n ⦄ → ℕ
copy0 n = suc (read n)
```

The enclosing evidence is available at run time so both builds can
check the same source. Agda 2.8.0 also accepted it. Every fresh
`agx check --jobs 1` process received 16 copies of the path and reported
194 definitions for each. Alternate build order, discard one warm-up
pair and record nine pairs with `/usr/bin/time -lp`.

Median wall time held at 0.08 s and user CPU at 0.06 s. Median peak RSS
changed from 22,118,400 to 22,003,712 bytes and retired instructions
increased from 795,186,461 to 801,883,311 (+0.84%).
[Raw pairs](samples.csv)
