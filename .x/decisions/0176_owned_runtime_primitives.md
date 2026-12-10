# Use measured primitives at their call sites

The Vize workspace dependencies cover several responsibilities already present
in agx. `Scan` owns byte search, `Intern` owns canonical text identities, and
`Incremental` owns the dependency graph for reused results. `Utf8.valid` now
bypasses scalar decoding for an ASCII prefix. The word mixer and static lookup
have shared libraries in `lib/hash` and `lib/static_map`. `Bitset` packs the
conditioned slot set in dependent coverage into native words.
[Vize dependency list](https://github.com/ubugeeei-prod/vize/blob/bf14cbffc40bab8d373a4322819c6632de10fe69/Cargo.toml#L164-L207)

| Area | Implementation criterion |
| --- | --- |
| `nonmax` | `Int_option` represents presence with a reserved maximum native integer. The incremental engine uses it for fresh identities and its bounded membership table. Paired reevaluation samples preserved checksums and allocation. |
| `smallvec` | `Inline_vec` provides an inline short-vector representation. Measure the enclosing record and actual arity distribution before choosing it for a caller. |
| `compact_str` and `ecow` | `Inline` packs up to seven bytes and shares longer immutable strings. Measure retained heap and publication back to callers as strings before replacing a field's representation. |
| `hashbrown` | Compare a packed-control, open-addressed table with the current interner buckets. Include seeded lookup, probing bounds, and resize behavior under concentrated collisions. |

Use the current lexer keyword matcher as the control for any perfect-hash
replacement. Check hot-path allocation with the pinned compiler and retain
small-input results alongside bulk throughput.

[Integer option samples](../bench/history/2026_12_10_int_option_membership/README.md)
