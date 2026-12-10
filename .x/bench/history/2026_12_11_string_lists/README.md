# String and character-list round trips

[Decision 0264](../../../decisions/0264_convert_strings_and_character_lists.md)
implements `primStringToList` and `primStringFromList`. The test input repeats
`aΣ猫😀` to create strings with 4,096, 16,384, and 65,536 scalar values. In each
module a `refl` proof compares `primStringFromList (primStringToList input)`
with the original literal. Both tools check the same source successfully.
The pinned corpus preserves all 2,919 outcomes, with 604 accepted files and
zero incomplete results.

Agda 2.8.0 checks from source with `--no-libraries --ignore-interfaces -i DIR`.
The agx release build uses OxCaml 5.4.0-ox9 and Dune 3.22.2. Both run on an
Apple M2 Max with macOS 26.6.2. Each order uses three warmups and fifteen
measured process runs per lane. The table reports total fresh process time,
including checking imported builtin modules.

| Scalars | Forward median ms, Agda / agx | Reverse median ms, Agda / agx | Median peak MiB, Agda / agx |
| ---: | ---: | ---: | ---: |
| 4,096 | 99.62 / 5.57 | 95.47 / 5.46 | 64.73 / 6.52 |
| 16,384 | 143.68 / 6.21 | 145.94 / 6.14 | 72.84–72.86 / 8.00 |
| 65,536 | 333.81 / 9.81 | 324.86 / 9.47 | 109.89 / 13.84 |

On the largest input, median wall time is 34.0–34.3 times lower and median
executed instructions are 3,360–3,361 million for Agda and 91.8–91.9 million
for agx.

[Samples](samples.csv)
