# String properties compatibility

OxCaml 5.4.0+ox release builds from `23b68c6` and the String properties
implementation checked the five pinned standard-library paths whose
first diagnostic in the [character order replay](../2026_12_11_char_order/README.md)
was the missing module. Both builds used the same include directory
and compact diagnostics.

| Root | Candidate outcome |
| --- | --- |
| `Data.String.Properties` | Accepted, 27 definitions |
| `Data.String.Instances` | Accepted, 1 definition |
| `Reflection.AST.Abstraction` | Missing `Agda.Builtin.Reflection` |
| `Reflection.AST.AlphaEquality` | Missing `Agda.Builtin.Reflection` |
| `Reflection.AST.Term` | Missing `Agda.Builtin.Reflection` |

Three accepted controls used five alternating pairs of fresh CLI
processes on Apple AArch64 with `/usr/bin/time -lp`. Each run had
successful status and byte-identical stdout across both builds.

| Workload | Definitions | Median instructions, baseline → candidate | Median peak RSS bytes, baseline → candidate |
| --- | ---: | ---: | ---: |
| `Data/String/Base.agda` | 39 | 1,077,572,379 → 1,081,403,119 | 33,832,960 → 33,914,880 |
| `Data/Char/Properties.agda` | 47 | 3,856,886,195 → 3,853,517,842 | 96,010,240 → 96,108,544 |
| `Data/Word64/Properties.agda` | 17 | 3,791,693,799 → 3,797,694,832 | 95,076,352 → 95,207,424 |

[Raw replay](replay.csv) · [Process counters](counters.csv)
