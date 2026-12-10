# Capsule scheduler trial

Baseline `bf8f15cb6d4469a21d92de28472f39b3b632a9c0`. Native release
builds used the pinned OxCaml `5.4.0-ox9` (compiler version
`5.4.0+ox`), Dune 3.22.2, and Capsule
`v0.18~preview.133.03+642` on an arm64 Apple M5 with 10 cores,
32 GiB RAM, and macOS 26.6.2.

| Variant | Scheduler policy |
| --- | --- |
| Atomic | Claim a batch with `Atomic.fetch_and_add`. Publish each result to its indexed atomic slot. |
| Capsule | Store the counter and result array in one capsule. Acquire its mutex for each batch claim and each result write. |
| Capsule batched | Use the same capsule and mutex. Collect a completed batch locally and publish it under one acquisition. |

All variants preserve the baseline batch width, worker-local state,
parallel callback execution, and ordered result collection. All ten
existing scheduler tests passed in each build. The three checkers agreed
byte for byte on stdout and stderr and had the same exit status on both
successful workloads and on a mixed batch with an unresolved name.

## Results

Elapsed time includes process startup. Each paired comparison used 36
blocks with one process run per variant and each of the six orders used
six times. The deltas are medians computed within blocks. Brackets report
95% percentile bootstrap intervals from 10,000 resampled blocks.

| Workload | Jobs | Atomic median (ms) | Capsule delta (ms) | Capsule batched delta (ms) |
| --- | ---: | ---: | ---: | ---: |
| Eight roots importing `Data.Nat.Base` | 4 | 31.59 | +0.22 [0.09, 0.58] | −0.01 [−0.21, 0.16] |
| Eight roots importing `Data.Nat.Base` | 8 | 27.99 | −0.08 [−0.70, 0.14] | −0.61 [−1.11, −0.12] |
| 24 independent roots | 8 | 6.13 | +0.04 [−0.07, 0.13] | +0.00 [−0.13, 0.10] |
| 48 maps of 4,096 cheap items | 4 | 10.75 | +215.18 [214.63, 217.46] | +18.47 [17.95, 18.68] |

Hyperfine 2.0.0 also ran four warmups and 24 measured launches per
variant for each case, plus a serial shared-import control and the
eight-worker scheduler case. In the serial control the three builds
take the same code path. In the eight-worker scheduler case median
wall times were 13.02 ms, 252.55 ms, and 31.93 ms, respectively.
The command used `-N --warmup 4 --runs 24` with
`--metrics time_wall_clock:ms,time_cpu:ms,instructions:M,memory_peak_resident:MiB`.

[Paired wall times](paired.csv) · [Hyperfine samples with CPU time, instructions, and peak RSS](hyperfine.csv)

## Reproduce

Create three copies of the baseline. Apply
[`capsule.patch`](capsule.patch) or
[`capsule_batched.patch`](capsule_batched.patch) to the respective
experiment copies with `git apply --unidiff-zero`. Make the pinned
`capsule` package visible to Dune in those copies and build
`agda-oxcide/bin/agx.exe` and
`lib/parallel/parallel_test.exe` with `--profile release`. The original
runs built the opam package source in the scratch workspace against the
same-version `base` and `capsule0` already installed in the development
switch.

For the shared-import workload, name eight Agda modules `Shared00`
through `Shared07`. Each opens `Data.Nat.Base using (ℕ)` and defines
`id : ℕ → ℕ` with `id n = n`. Use
`--include .x/fixtures/git/standard_library/src` with standard-library
revision `2a5a0dec0a3cb5c87468ce101388a513d39dbf10`. For the independent
workload, create `Batch00` through `Batch23`, each with
`{-# OPTIONS --safe --without-K #-}` and 128 definitions. Write
`id000 : (A : Set) → A → A` with `id000 A value = value`. Give
the other definitions the same type and make each body apply the
previous identity to `A` and `value`. Invoke
`agx check --jobs <jobs> --diagnostics compact` with the files in
numeric order.

For the scheduler workload, build this harness in each copy as an
executable linked with `agx-parallel`. Run it as
`bench.exe <jobs> 4096 48`.

```ocaml
let (work @ portable) value =
  ((value * 59) lxor (value lsr 2)) land 0xffff

let () =
  let jobs = int_of_string Sys.argv.(1) in
  let size = int_of_string Sys.argv.(2) in
  let rounds = int_of_string Sys.argv.(3) in
  let input = List.init size Fun.id in
  let expected = List.map work input in
  for _ = 1 to rounds do
    let actual = Parallel.map ~max_workers:jobs work input in
    assert (actual = expected)
  done;
  Printf.printf "%d %d\n" rounds (List.fold_left ( + ) 0 expected)
```
