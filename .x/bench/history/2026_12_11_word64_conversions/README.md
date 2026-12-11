# Word64 layout and checker controls

The pinned OxCaml native compiler built three packed representations on
Apple AArch64. Each representation used a variant with one ordinary tagged
case and one word case. The probe forced 100,000 fresh values and divided
the change in GC allocation by the number of values. It serialized and
restored a value containing the largest supported Nat.

| Word payload | Heap bytes per value | Checked serialization result |
| --- | ---: | --- |
| Two tagged 32-bit limbs | 24 | 35 bytes, equal after restore |
| Unboxed `int64_u` | 16 | Mixed block rejected |
| Boxed `int64` | 40 | 33 bytes, equal after restore |

For equivalent source checks, both binaries used the pinned OxCaml release
profile and the same standard-library revision. The baseline was
`18401fd`. Each measured process checked one source file. The harness
first required identical stdout and successful exit from both binaries.
Nine pairs alternated the binary order and averaged three processes per
sample. Five additional pairs recorded Darwin process counters separately.

| Workload | Definitions | Median wall ms, base → new | Median CPU ms, base → new | Median instructions, base → new | Median peak RSS bytes, base → new |
| --- | ---: | ---: | ---: | ---: | ---: |
| `Data.Nat.Base` | 77 | 40.991 → 44.787 | 34.486 → 35.084 | 213,959,385 → 214,711,527 | 20,561,920 → 20,496,384 |
| `Data.Char.Base` | 5 | 42.376 → 45.330 | 35.118 → 35.807 | 220,650,268 → 221,993,732 | 20,578,304 → 20,496,384 |

Instruction medians increased by 0.35% and 0.61% respectively. CPU
sample ranges overlap on both controls. The compatibility replay
separately advanced `Data.Word64.Base` from a missing builtin module
to four checked definitions.

[Timing samples](samples.csv) · [Process counters](counters.csv)
