# Static string lookup

`agx-static-map` builds an owned perfect-hash table for a static byte-string map or
set. It processes larger buckets first, finding a displacement whose candidate
slots are distinct and empty. Singleton buckets use the first remaining slot.
A completed layout publishes its bucket and slot arrays as immutable arrays.
Borrowed lookups hash the requested range once, then compare the selected key
byte-for-byte. A hit returns its already boxed option.

The builder rejects duplicates and limits keys, key bytes, seed retries,
displacement attempts, and total placement probes. The embedded Agda module
library builds its eight-name index once and uses the original lookup if index
construction fails. Keyword scanning continues to use its length dispatch.

The colocated models cover exact slot verification and the library's lookup
selection. Native tests exercise the bounded placement implementation,
including an 8,192-key shared-prefix map and byte ranges with arbitrary bytes.
The dynamic allocation test recorded the 80-byte counter overhead for 10,000
borrowed hits and misses. OxCaml also checks the lookup implementations with
`[@zero_alloc strict]`.

## Measured consumer

A paired release probe ran the original `List.assoc_opt` expression and the
integrated `Library.find` on an Apple M5 Pro with OxCaml 5.4.0+ox at `-O3`.
Each of nine alternating pairs per workload ran 2,097,152 lookups. The
hit-only workload cycled through all eight embedded names. The mixed workload
added `Data.List.Base`, `Data.Fin.Base`, `Relation.Binary`,
`Agda.Builtin.Float`, `Agda.Builtin.Char`, `Agda.Builtin.Byte`,
`Agda.Builtin.Text`, and `Data.Nat.Properties`. Return values were reduced
to the same total source-length checksum in each pair.

| Workload | List median ns/lookup | PHF median ns/lookup | List bytes/lookup | PHF bytes/lookup |
| --- | ---: | ---: | ---: | ---: |
| Hits | 62.779 | 36.258 | 16 | 0 |
| Mixed | 94.284 | 32.234 | 8 | 0 |

The allocation values exclude the fixed counter overhead. These timings cover
embedded name lookup in isolation. [Raw samples](../bench/history/2026_12_10_phf_library/lookup.csv)
