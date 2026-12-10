# Qualified operator benchmark

The base is `5856c22` and the candidate is `f132c9e`. Both use
the development profile and pinned OxCaml 5.4.0+ox on an Apple M5 Pro,
Darwin 25.4.0 arm64. Both check the same generated 128-definition workload
and the same standard-library `Effect.Functor` at revision `2a5a0dec`.

| Generated check | Base CPU ns/operation | Candidate CPU ns/operation | Change | Heap bytes/operation |
| --- | ---: | ---: | ---: | ---: |
| 32 iterations, 10 batches | 1,010,969 | 1,084,234 | +7.2% | 2,457,794.5 |
| 256 iterations, 8 batches | 1,055,240 | 1,072,541 | +1.6% | 2,457,794.5 |

Run the native benchmark with
`bench-agda agda_check --iterations 32 --runs 5 --warmup 2`
or `bench-agda agda_check --iterations 256 --runs 2 --warmup 1`.
The short batches used one pair in each order. The longer batches used two
pairs in each order. The reported values are medians. Each 32-iteration
sample produced checksum 4096 and each 256-iteration sample produced 32768.

For `Effect.Functor`, time eight paired fresh invocations of
`agx check --diagnostics compact --include PATH/src PATH/src/Effect/Functor.agda`
under macOS `time -lp`. Both binaries accepted the same 10 definitions.
Median instructions retired rose from 175.3 million to 176.8 million (+0.9%).
Median peak RSS was 18.36 MB in both cases. Wall-time medians were 0.03 s
and 0.05 s, with per-binary ranges overlapping at 0.03–0.06 s on the shared
development host.

[Generated check samples](generated.csv) · [Standard-library samples](functor.csv)
