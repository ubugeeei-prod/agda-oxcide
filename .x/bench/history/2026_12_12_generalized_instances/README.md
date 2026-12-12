# Instance fields during generalization

Compare `bac19325` with [decision 0751](../../../decisions/0751_generalized_instance_scope.md)
on Darwin arm64, OxCaml 5.4.0+ox, Dune development profile. Use the
generalized instance field case in `instances_test.ml` with the natural
number and equality imports. Omit the final `law` and repeat the two lines
defining `agrees` with numeric suffixes 0 through 255 in module M.
Agda 2.8.0 accepted the source.

Each fresh `agx check --jobs 1` received the same path 12 or 36 times.
All processes succeeded and printed 264 definitions per input. Alternate
the build order in each pair, starting with the baseline in a discarded
warm-up pair. Medians from [the timed pairs](samples.csv) use
`/usr/bin/time -lp`.

| Paths | Pairs | Wall seconds | User seconds | Peak RSS bytes | Retired instructions |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 12 | 9 | 0.10 → 0.12 | 0.08 → 0.10 | 22,921,216 → 23,101,440 | 907,980,544 → 909,026,584 |
| 36 | 11 | 0.41 → 0.42 | 0.32 → 0.32 | 23,724,032 → 23,642,112 | 2,668,336,130 → 2,668,641,925 |

Wall medians increased by 20% and 2.4%. Concurrent builds and a 10 ms
timer resolution limit the comparison. Both instruction medians changed
by less than 0.2%. Retain the change for correctness.
