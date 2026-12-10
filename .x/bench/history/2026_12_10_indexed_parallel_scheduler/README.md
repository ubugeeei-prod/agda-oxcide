# Indexed parallel scheduler

The baseline is `7f68d44916c5865e4519fbc17e71945f5ec83c5c`. The batched
scheduler is `3e43b853770b2686f738aae694d496baa319523a`. Both variants were
built with the project's pinned OxCaml 5.4.0+ox toolchain on a 15-core Apple M5
Pro with 48 GiB RAM and Darwin 25.4.0 arm64.

## Scheduler

An isolated executable mapped over prebuilt lists. Tiny callbacks did one
multiply and one XOR. The skewed callback ran a 1,600-iteration integer loop
for every 32nd item. Each process made three warmup maps and checked the
whole ordered result against `List.map`. It then timed repeated maps and an
ordered checksum fold. Both schedulers produced the same checksum for each
workload.

Eight pairs alternated execution order for every final workload. Each
percentage is the median of the within-pair changes relative to the
baseline. Heap bytes come from the change in
`minor_words + major_words - promoted_words` across all domains. The
timed interval excludes both `Gc.stat` snapshots. Peak RSS, retired
instructions, and CPU cycles come from `/usr/bin/time -lp` and cover the
entire process, including warmups and domain startup. Short scheduler runs
show substantial variation in the whole-process CPU counters.

| Workload | Workers | Items | Maps | Elapsed | Heap bytes | Peak RSS | Instructions | Cycles |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Tiny | 1 | 16,384 | 32 | −0.23% | 0.00% | −0.12% | +0.02% | +1.34% |
| Tiny | 2 | 16,384 | 32 | −70.01% | −86.45% | −52.49% | +12.27% | +2.49% |
| Tiny | 8 | 16,384 | 32 | −16.82% | −86.81% | −45.70% | +14.17% | −10.70% |
| Tiny | 8 | 256 | 160 | +0.93% | −78.33% | −34.26% | +23.76% | +23.25% |
| Skewed | 8 | 16,384 | 32 | +5.64% | −86.74% | −48.34% | +21.24% | −5.30% |

[Raw scheduler samples](scheduler.csv)

The exploratory single-claim candidate used the same indexed slots with
batch width fixed at one. Its six pairs per workload used shorter runs. It
measured a 27.85% elapsed increase on the large eight-worker tiny case and
an 11.83% increase on the skewed case, alongside heap reductions of 86.61%
and 86.74%. These measurements motivated batching. The final scheduler uses
adaptive widths from one to sixteen items. The initial and final rounds have
their own paired baselines and use different map counts.

[Raw single-claim samples](single_claim.csv)

## Release checker

The same baseline and batched scheduler built the release
`agda-oxcide/bin/agx.exe` target with Dune 3.22.2. Each invocation checked
independent generated modules using either `--jobs 1` or `--jobs 8`. Files
were named `Input0.agda` onward and paired executables received them in
numeric order. Each module contained four or 96 independent definitions of
the form below, numbered starting from zero.

```agda
module Input0 where

choose0 : (A : Set) → A → A
choose0 A x = x
```

For each workload and job count, three warmup pairs preceded eleven measured
pairs with alternating executable order. All 168 invocations exited
successfully and produced byte-identical output within each workload. The
table reports median paired changes in Darwin `/usr/bin/time -l` counters.

| Workload | Jobs | Files | Total definitions | Peak RSS | Instructions | Cycles |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Small | 1 | 16 | 64 | +0.71% | +0.35% | +2.41% |
| Small | 8 | 16 | 64 | +0.98% | +0.45% | −1.58% |
| Batch | 1 | 256 | 1,024 | +0.35% | +0.14% | +1.32% |
| Batch | 8 | 256 | 1,024 | +0.81% | +0.25% | −1.04% |
| Dependent | 1 | 24 | 2,304 | 0.00% | +0.05% | +0.56% |
| Dependent | 8 | 24 | 2,304 | +0.07% | +0.11% | +1.75% |

[Raw release checker samples](cli.csv)

## Reproduce the isolated workload

Put the following harness in `scheduler.ml` beside copies of each revision's
`lib/parallel/parallel.ml` and `parallel.mli`. Build each executable with the
same pinned compiler and `MACOSX_DEPLOYMENT_TARGET=26.0`.

```sh
ocamlopt -O3 -zero-alloc-check all -alert @unsafe_multidomain \
  -I +threads -I +unix unix.cmxa threads.cmxa \
  parallel.mli parallel.ml scheduler.ml -o scheduler.exe
/usr/bin/time -lp ./scheduler.exe tiny 8 16384 32
```

```ocaml
let heap_bytes () =
  let stat = Gc.stat () in
  (stat.minor_words +. stat.major_words -. stat.promoted_words)
  *. float_of_int (Sys.word_size / 8)

let () =
  let skewed = Sys.argv.(1) = "skewed" in
  let jobs = int_of_string Sys.argv.(2) in
  let size = int_of_string Sys.argv.(3) in
  let passes = int_of_string Sys.argv.(4) in
  let items = List.init size Fun.id in
  let (task @ portable) index =
    if skewed && index land 31 = 0 then (
      let mutable value = index in
      for step = 1 to 1600 do
        value <- ((value * 33) + step) land 0xffff
      done;
      value)
    else (index * 3) lxor 7
  in
  let expected = List.map task items in
  let run () = Parallel.map ~max_workers:jobs task items in
  for _ = 1 to 3 do
    if run () <> expected then failwith "different ordered output"
  done;
  let expected = passes * List.fold_left ( + ) 0 expected in
  let before = heap_bytes () in
  let start = Unix.gettimeofday () in
  let mutable checksum = 0 in
  for _ = 1 to passes do
    checksum <- checksum + List.fold_left ( + ) 0 (run ())
  done;
  let seconds = Unix.gettimeofday () -. start in
  let bytes = heap_bytes () -. before in
  if checksum <> expected then failwith "scheduler checksum";
  Printf.printf "result,%.6f,%.0f,%d\n" seconds bytes checksum
```
