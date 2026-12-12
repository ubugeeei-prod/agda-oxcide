# Semantic JIT trials

Compare `3175f041` (the Cranelift-free JIT that maps a constant-return
function for each call) with `36f35eca`. Both executables used the project’s
OxCaml 5.4.0+ox and Dune release profile on the same Apple M4 Max, macOS
26.0 arm64. Two series of eleven rounds used the same binaries and rotated
the workloads and the order of variants. Tables show the median of all 22
batch means on this shared host. [All 506 observations](samples.csv)

## Closed programs

Both in-process variants check the module once outside the timed batch.
Every run checks the tagged answer. The selector returns true and the
256-visit chain returns 1. The multiplier returns 42.

| In-process workload | Baseline ns/call | Direct result ns/call | Speedup |
| --- | ---: | ---: | ---: |
| Builtin 6 × 7 | 10,496.6 | 143.5 | 73.1× |
| Binary Boolean selector | 10,593.1 | 177.2 | 59.8× |
| 256-visit Nat alias chain | 14,319.0 | 3,566.9 | 4.0× |

Fresh `agx run` processes for the multiplier took 13.845 ms before and 15.292 ms after. Each sample includes eight process starts, file reads, complete checks, runs and captures of stdout and stderr. The ranges overlap. Old and new processes returned `42\n`, exit 0 and empty stderr on every call. The OCaml allocation counter reports 104 B per in-process multiply for both versions. The old per-call executable mapping is outside that counter.

In the combined trial the new CLI took longer in 17 of 22 pairs. The median
paired increase was 11.1%. A separate CLI-only run compared process startup,
type checking, and execution. Each command used twelve alternating pairs
of eight invocations with identical output and exit status. [CLI pairs](cli_pairs.csv)

| Fresh process | Baseline ms | New ms |
| --- | ---: | ---: |
| `agx --version` | 10.520 | 10.325 |
| `agx check` | 12.534 | 12.850 |
| `agx run` | 11.460 | 11.687 |

The shared-host runs quantify variability in process time. The reliable speedup
in these measurements is in the checked scalar execution path.

## Runtime specialization

The Boolean selects between `42 : Nat` and `false : Bool` through a checked
result family. The vector program selects between zero and its head. Every
iteration checks the expected scalar and alternates the runtime Boolean.

| Workload | ns/op | OCaml B/op |
| --- | ---: | ---: |
| Specialize at the supplied index and interpret | 250.4 | 400 |
| Interpret a retained residual | 19.9 | 0 |
| Create session, prepare native handle and call once | 9,629.7 | 760 |
| Call a retained native handle | 25.1 | 16 |
| Look up warm handle and call | 30.0 | 32 |
| Fresh vector session, prepare and call once | 9,775.8 | 872 |
| Call a retained vector handle | 31.3 | 16 |
| Warm lookup and call, alternating lengths 1 and 4,096 with the same head | 36.5 | 48 |

Vector element validation happens once before these batches. Both vectors
are immutable. Reuse reads only the head to identify a prepared program.
The typed residual interpreter returns its stored values directly. Native
calls reconstruct the tagged result and pay for the FFI call. A live native
selector owns a 16 KiB mapping on this host. Reclaiming a dead handle releases
the mapping during a collection.

## Type checking

The reduction benchmark evaluates alternating concrete applications of the
checked Boolean family and verifies each global type id. The full benchmark
checks 512 uses, alternating two sources that differ by one additional
definition. It includes scanning, parsing, elaboration and checking, with
declaration counts and remaining fuel matched against the reference for
each source. Each full check starts a fresh state.

| Mode | Isolated reduction ns/op | Full check ms | Full check observed range ms | Live OCaml words after full GC |
| --- | ---: | ---: | ---: | ---: |
| Reference | 43.26 | 5.594 | 4.580–6.184 | 84,273 |
| Cached leaf | 36.45 | 5.540 | 4.758–6.105 | 84,308 |
| Native proposal with leaf check | 39.18 | 5.554 | 5.058–6.497 | 84,314 |

The baseline full reference check took 5.393 ms. The last native check used 514 cached leaves and verified 507 native proposals. The native threshold is eight concrete hits per plan. Both shortcuts reduce the median cost of the isolated type-family application. The full-check timings overlap.

## Results with the constructor rewrite guard

The `9c588ec2` implementation checks active rewrite rules on builtin Boolean
constructors before scalar lowering. This prevents a program that declares a
rewrite from false to true from executing a case using the original ordinal.
The full experiment was repeated for eleven rounds on the same host against
`3175f041`. This comparison also includes the intervening cubical updates on
main. [All 253 follow-up observations](guard_samples.csv)

| Closed input | Baseline ns | Guarded version ns | Speedup |
| --- | ---: | ---: | ---: |
| 6 × 7 | 6,547.9 | 93.9 | 69.7× |
| Boolean selector | 6,427.0 | 108.0 | 59.5× |
| 256-visit chain | 8,981.5 | 2,259.0 | 4.0× |

Fresh CLI multiply took 6.498 and 6.706 ms. Repeated indexed dispatch took 13.7 ns in the residual interpreter and 17.5 ns through a prepared native handle. Preparation plus one call took 5.87 µs. The prepared vector projection took 20.2 ns per call.

Reference, cached and verified native type-family reduction took 26.99, 21.15 and 23.14 ns per application. Corresponding full checks took 3.177, 3.177 and 3.157 ms.

## Reproduce

Use the pinned switch from the repository root.

```sh
dune exec --profile release .x/bench/bench.exe -- jit-trial multiply 10000
dune exec --profile release .x/bench/bench.exe -- jit-trial reuse 500000
dune exec --profile release .x/bench/bench.exe -- jit-trial head-cached 250000
dune exec --profile release .x/bench/bench.exe -- jit-trial native 12
```

All other workload names and batch sizes appear in the CSV. For the baseline,
apply [the measurement harness](baseline.patch) to a separate checkout of
`3175f041` and run `dune exec --profile release timing/closed_trial.exe -- multiply 10000`.
For the CLI comparison build the release `agx.exe` in both checkouts and run
each on a file importing `Agda.Builtin.Nat` with `main : Nat` and `main = 6 * 7`.

Each in-process sample runs one warmup operation, performs a full major GC,
then records monotonic wall time and OCaml allocated bytes for the batch.
The retained words cover the process’s live OCaml heap after another full
collection with the workload and last check kept alive. Executable pages
are accounted separately. Only full-check rows report reduction counters.
