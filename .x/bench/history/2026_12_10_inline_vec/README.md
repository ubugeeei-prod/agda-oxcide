# Inline vector allocation

Baseline `77c32ebd4b9e5786a331da93882337e6f3a76326` supplies the tree and
its lexer caller. `Inline_vec` is from
`828a9c6036bd5132d5565c8de733066599ed4cbc`. Measurements used the pinned
OxCaml 5.4.0+ox with `-O3` on a 15-core Apple M5 Pro, 48 GiB RAM, and
Darwin 25.4.0 arm64.

## Vector copies

Each pair compares `Iarray.of_array` with `Inline_vec.of_array`. Both
implementations own an immutable snapshot of a prebuilt mutable array. The
direct case copies, reads the length, and does one checked lookup. The record
case also stores the result and the loop index in a record before reading
them. `Sys.opaque_identity` keeps each value or record materialized across
the read. Each recorded run checks its checksum against the source.

Six pairs alternated process order for each row. Each process warmed the code
with 10,000 iterations before the timed loop. The entries beneath “Heap”
are bytes allocated per operation after subtracting the fixed 80-byte
measurement overhead. Elapsed and retired-instruction percentages are medians
of the six paired changes. The internal timer covers the measured loop.
`/usr/bin/time -lp` hardware counters and peak RSS cover the entire process.

| Layout | Width | Iterations | Array heap | Inline heap | Elapsed | Instructions |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| direct | 0 | 500,000 | 0 | 0 | +53.08% | +14.72% |
| direct | 1 | 500,000 | 16 | 0 | -72.72% | -57.93% |
| direct | 2 | 500,000 | 24 | 0 | -71.86% | -59.29% |
| direct | 3 | 500,000 | 32 | 32 | +9.96% | +4.45% |
| direct | 16 | 250,000 | 136 | 136 | +3.32% | +3.80% |
| direct | 128 | 100,000 | 1032 | 1032 | +2.22% | +2.14% |
| record | 0 | 500,000 | 24 | 40 | +30.96% | +15.69% |
| record | 1 | 500,000 | 40 | 40 | -61.36% | -53.40% |
| record | 2 | 500,000 | 48 | 40 | -62.44% | -54.72% |
| record | 3 | 500,000 | 56 | 72 | +6.14% | +5.34% |
| record | 16 | 250,000 | 160 | 176 | +4.23% | +4.82% |
| record | 128 | 100,000 | 1056 | 1072 | +2.30% | +2.85% |

Widths one and two removed the direct heap allocation. In a record, a
two-element vector saved one machine word. Width one matched the record
baseline. Empty and wide vectors added two words when embedded. The wide
direct cases kept the same heap allocation and took 2% to 10% longer in
this copy-and-read workload. Empty direct values used zero heap bytes in
both implementations.

[Raw paired samples](vectors.csv)

## Tree shapes

The existing `Lex.tree` entry point preallocates one child per concrete
token and builds a flat root. The owned fixtures and the four files sampled
from standard-library commit
`2a5a0dec0a3cb5c87468ce101388a513d39dbf10` produced 55 to 7,187 children.
The profiler verifies literal reconstruction and compares every root's
child count with the token count. It then times 25 constructions using a
zero-capacity interning store and tokens scanned before the timer. These are
observations of the existing tree, with its current offsets and array copies.

[Raw tree observations](tree.csv)

## Reproduction

Build `lib/inline_vec/inline_vec.cmxa`,
`agda-oxcide/syntax/lex/lex.cmxa`, `lib/text_source/source.cmxa`,
`lib/text_utf8/utf8.cmxa`, and `lib/tree/tree.cmxa` with the pinned Dune
release profile. Compile the harnesses with the same
`ocamlopt -O3 -zero-alloc-check all -alert @unsafe_multidomain` and
`MACOSX_DEPLOYMENT_TARGET=26.0`. Add each referenced library's object
directories to the compiler search path and link `unix.cmxa` and the
corresponding native archives. The tree harness takes repository-relative
paths from [tree.csv](tree.csv). Pass the result layout, variant, width, and
iterations to the vector harness. Collect whole-process counters with
`/usr/bin/time -lp`, alternating array and inline order for each pair.

`inline_vec_bench.ml`

```ocaml
type array_holder = { data : int iarray; index : int }
type vector_holder = { data : int Inline_vec.t; index : int }

let array_read data index =
  let length = Iarray.length data in
  length + if index < length then Iarray.unsafe_get data index else 0

let vector_read data index =
  Inline_vec.length data
  + match Inline_vec.get data index with This value -> value | Null -> 0

let measure run iterations =
  Gc.full_major ();
  let before = Gc.allocated_bytes () in
  let start = Unix.gettimeofday () in
  let mutable checksum = 0 in
  for index = 0 to iterations - 1 do
    checksum <- checksum + run index
  done;
  let seconds = Unix.gettimeofday () -. start in
  let bytes = Gc.allocated_bytes () -. before in
  (seconds, bytes, checksum)

let () =
  let layout = Sys.argv.(1) in
  let variant = Sys.argv.(2) in
  let width = int_of_string Sys.argv.(3) in
  let iterations = int_of_string Sys.argv.(4) in
  let source = Sys.opaque_identity (Array.init width (fun index -> index + 1)) in
  let position index = index mod (width + 1) in
  let run =
    match (layout, variant) with
    | "direct", "array" ->
        fun index ->
          let data = Sys.opaque_identity (Iarray.of_array source) in
          array_read data (position index)
    | "direct", "inline" ->
        fun index ->
          let data = Sys.opaque_identity (Inline_vec.of_array source) in
          vector_read data (position index)
    | "record", "array" ->
        fun index ->
          let holder : array_holder =
            Sys.opaque_identity
              ({ data = Iarray.of_array source; index } : array_holder)
          in
          array_read holder.data (position holder.index)
    | "record", "inline" ->
        fun index ->
          let holder : vector_holder =
            Sys.opaque_identity
              ({ data = Inline_vec.of_array source; index } : vector_holder)
          in
          vector_read holder.data (position holder.index)
    | _ -> failwith "unknown workload"
  in
  ignore (measure run (min iterations 10_000));
  let seconds, bytes, checksum = measure run iterations in
  let expected =
    let mutable total = 0 in
    for index = 0 to iterations - 1 do
      let offset = position index in
      total <- total + width + if offset < width then source.(offset) else 0
    done;
    total
  in
  if checksum <> expected then failwith "different result";
  Printf.printf "result,%.9f,%.0f,%d\n" seconds bytes checksum
```

`tree_profile.ml`

```ocaml
let profile path =
  let source = In_channel.with_open_bin path In_channel.input_all in
  let tokens = Lex.scan (Source.of_string source) in
  let store = Tree.create_store ~capacity:0 in
  let verified = Lex.tree store tokens in
  let width = Tree.child_count (Tree.root verified) in
  if width <> Lex.count tokens || Tree.to_string verified <> source then
    failwith "tree did not preserve source";
  let iterations = 25 in
  Gc.full_major ();
  let before = Gc.allocated_bytes () in
  let start = Unix.gettimeofday () in
  let mutable checksum = 0 in
  for _ = 1 to iterations do
    checksum <- checksum + Tree.width (Lex.tree store tokens)
  done;
  let seconds = Unix.gettimeofday () -. start in
  let bytes = Gc.allocated_bytes () -. before in
  if checksum <> iterations * String.length source then
    failwith "tree width changed";
  Printf.printf "%s,%d,%d,%d,%.0f,%.9f\n" path (String.length source) width
    iterations bytes seconds

let () =
  print_endline "path,source_bytes,child_count,iterations,heap_bytes,seconds";
  Array.iteri (fun index path -> if index > 0 then profile path) Sys.argv
```
