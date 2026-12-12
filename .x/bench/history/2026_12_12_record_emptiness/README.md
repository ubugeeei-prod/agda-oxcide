# Record emptiness at the search boundary

Compare `16412b9e` with the same tree plus the
[depth check](../../../decisions/0749_health_record_emptiness.md)
on Darwin arm64, OxCaml `5.4.0+ox`, Dune development profile. Each sample
times a fresh `agx check` process from launch through collecting stdout and
exit status. Require exit zero and the exact checked filename and definition
count. Alternate the order of each pair. Discard two warm-up pairs and keep
ten measured pairs per workload in each run.

| Workload | Definitions | First medians, ms | Repeat medians, ms |
| --- | ---: | ---: | ---: |
| Nested boxes | 260 | 31.585 → 31.855 | 29.130 → 29.195 |
| Data.Nat.Properties | 2,099 | 414.425 → 414.175 | 416.240 → 420.065 |

The direct workload was slightly slower in both runs. The control changed
direction between runs. The reason to retain the change is its correction
to the diagnostic beyond the limit. These timings establish no speedup.
[First samples](first.csv) · [Repeat samples](repeat.csv)

For the direct workload, start a safe module with the following declarations.

```agda
data Empty : Set where
record Box (A : Set) : Set where
  field get : A
```

Append 256 functions `elim1` through `elim256` with a type of the form
`Box (Box (Empty)) → Empty`, using exactly 32 nested applications of
`Box` for each domain. Give each function one absurd clause, such as
`elim1 ()`. For the control, pass the pinned standard library's `src`
directory to `--include` and check `Data/Nat/Properties.agda` under it.
The 33-layer case has different diagnostics across the builds and is
covered separately by the executable tests.
