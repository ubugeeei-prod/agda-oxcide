# Character properties compatibility

OxCaml 5.4.0+ox release builds from `c8336e0` and the Char properties
implementation checked the 13 standard-library paths whose first
diagnostic in the [initial replay](../2026_12_11_fixture_compatibility_5babae4/standard_library.json)
was the missing module. Both builds used the same include directory
and compact diagnostics.

Baseline checks first report the unavailable `Agda.Builtin.Char.Properties`
at `Data/Char/Properties.agda:48:1`. All candidate checks pass that
import and first report a type mismatch at `Data/Char/Properties.agda:164:13`.
The application `Refl.antisym _≡_ refl ℕ.<-asym` is inferred with a Nat
carrier where the expected type has a Char carrier.

Three accepted controls used five alternating pairs of fresh CLI
processes on Apple AArch64 with `/usr/bin/time -lp`. Each run had
successful status and byte-identical stdout across both builds.

| Workload | Definitions | Median instructions, baseline → candidate | Median peak RSS bytes, baseline → candidate |
| --- | ---: | ---: | ---: |
| `Data/Char/Base.agda` | 5 | 222,161,571 → 222,672,249 | 20,627,456 → 20,627,456 |
| `Data/Word64/Properties.agda` | 17 | 3,798,732,979 → 3,794,459,391 | 95,715,328 → 95,649,792 |
| `Data/Nat/Base.agda` | 77 | 216,235,850 → 216,311,810 | 20,480,000 → 20,578,304 |

[Raw replay](replay.csv) · [Process counters](counters.csv)
