# OxCaml article experiments

OxCaml `5.4.0-ox9` (`5b5f19c`), hyperfine 2.0.0, Apple M5, macOS
26.6.2 arm64. Release project baseline `48aeb03`. The standalone
probe uses `ocamlopt -g -O3 -zero-alloc-check all`. The
[decision record](../../../decisions/0204_oxcaml_article_experiments.md)
links the articles and describes the application to the project.

## Span representation

Compile [span_bench.ml](https://github.com/mizchi/skills/blob/main/ocaml/assets/span_bench.ml)
as described in the skill. Use 32,768 batches of 256 operations.
Every variant prints checksum 4,374,659,072. Hyperfine runs the
binary directly with five warmups and 25 samples per variant.
[Hyperfine samples](span_hyperfine.csv)

| Variant | GC bytes per step, excluding 80 B per run | Wall mean ± σ (ms) | Median instructions (M) | Median peak RSS (MiB) |
| --- | ---: | ---: | ---: | ---: |
| Heap record | 24 | 15.85 ± 0.15 | 536.50 | 10.78 |
| Local record | 0 | 17.68 ± 0.62 | 599.71 | 2.80 |
| Unboxed product | 0 | 13.21 ± 0.54 | 398.39 | 2.80 |
| Inlined record consumer | 0 | 8.98 ± 0.39 | 306.08 | 2.80 |

The local variant retains `alloc_local` and the caller's region setup
and teardown in the Cmm dump. The unboxed product returns two values
without an allocation. The inlined consumer becomes arithmetic
without an aggregate or constructor call. The heap constructor still
allocates, and annotating its consumer with `[@zero_alloc strict]`
causes compilation to fail.

The [paired samples](span_paired.csv) cover all 24 orders of the four
commands twice, shuffled with seed 554409. The median wall differences
against the heap case are +1.499 ms for local, −2.772 ms for product,
and −7.131 ms for inline. The 95% bootstrap intervals are
[+1.378, +1.692], [−2.874, −2.659], and [−7.448, −6.669] ms.

## Existing project kernels

Build the release benchmark with
`dune build --profile release .x/bench/bench.exe`. Run
`bench WORKLOAD --iterations 65536 --warmup 3 --runs 11`. Each pair
runs in both orders in separate processes. Checksums match within each
pair. The benchmark measures CPU in the process and reads the GC
allocation delta. [Raw samples](agx_kernels.csv)

| Workload | Median CPU ns/op | Heap bytes per op, excluding fixed overhead |
| --- | ---: | ---: |
| `scan_scalar_early` | 2.510 | 0 |
| `scan_swar_early` | 5.898 | 0 |
| `scan_scalar_late` | 470.840 | 0 |
| `scan_swar_late` | 391.273 | 0 |
| `scan_scalar_miss` | 471.611 | 0 |
| `scan_swar_miss` | 391.579 | 0 |
| `source_equal` | 4.425 | 0 |
| `source_copy` | 8.812 | 64 |

Scan cases use 1,024-byte inputs, with first matches in the initial
four positions after offset zero, in the final four positions, or
absent. Source cases compare the same 32-byte range with matching
and nonmatching inputs.

## Reused capacity and the I/O boundary

[buffer_reuse.ml](https://github.com/mizchi/skills/blob/main/ocaml/assets/buffer_reuse.ml)
preallocates 1,024 elements and performs 256 refills. Both containers
produce identical values and report 80 allocated bytes in the sampled
loop, measurement overhead. `Dynarray.capacity` remains 1,024.
The pin's implementation stores values directly. This finding covers
already-sized integer storage.

Separately, annotating `input channel buffer 0 (Bytes.length buffer)`
inside a wrapper with `[@zero_alloc strict]` fails at `caml_ml_input`.
A preallocated buffer does not establish a heap allocation contract for
channel I/O on this pin.
