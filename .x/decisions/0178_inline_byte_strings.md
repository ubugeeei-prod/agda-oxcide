# Inline byte strings

`agx-text-inline` owns byte strings in an unboxed pair of fields. The low
three bits of the packed integer encode the length. The remaining bits store
up to seven bytes on a 64-bit target. A nullable immutable string supplies
longer values. Embedded storage supports arbitrary bytes, including zero bytes
and malformed UTF-8.

`of_string` shares the immutable backing string for a long value.
`of_short_slice` takes ownership of a short borrowed range by packing its
bytes. `copy_slice` copies exactly the requested bytes when the range exceeds
the inline capacity. Reading, comparing, and blitting have strict
zero-allocation checks. Conversion to `string` materializes nonempty inline
bytes and shares the spill. The Agda model describes byte preservation and the
inline capacity. Native tests check the word encoding, range checks, and
sharing, including every byte in every inline lane.

## Measurement

Nine alternating release pairs ran on an Apple M5 Pro using OxCaml 5.4.0+ox
with `-O3`. The retention workloads created arrays of 131,072 records. Each
record held an index and an ordinary or inline text field. Allocations include
the records, array, and copied strings. Retained figures use the reachable
heap size of the resulting array. The short inputs were `name`, `dune`,
`lib`, `module`, `modules`, `flags`, `agx`, and `x`. URI inputs came
from the workspace tests and dependent-check benchmark. Conversion workloads
read the same eight fields repeatedly for 1,048,576 operations. All paired
checksums matched.

| Workload | String median ns/op | Inline median ns/op | String allocation B/op | Inline allocation B/op | String retained B/op | Inline retained B/op |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Retain short borrowed field | 14.012 | 9.749 | 48 | 40 | 48 | 40 |
| Retain full-range borrowed URI field | 6.333 | 31.929 | 32 | 73 | 32 | 73 |
| Retain owned URI field | 5.272 | 6.262 | 32 | 40 | 32 | 40 |
| Repeated short conversion | 1.193 | 8.973 | 0 | 16 | — | — |
| Repeated URI conversion | 1.342 | 1.416 | 0 | 0 | — | — |

The workspace interner receives full URI strings. On the pinned runtime,
full-range `String.sub` shares the input. Keeping the current representation
also avoids an extra field word when storing long URIs. Inline storage is
available to consumers that retain many short borrowed fields and can read or
blit them directly. [Raw samples](../bench/history/2026_12_10_text_inline/retention.csv)
