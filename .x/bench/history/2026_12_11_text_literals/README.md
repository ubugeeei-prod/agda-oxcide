# Quoted literals and word-at-a-time scanning

Compare release builds of `2d35bfe` and that revision plus
[decision 0258](../../../decisions/0258_check_character_and_string_literals.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS
26.6.2. Hyperfine 2.0.0 starts a fresh process for every sample.

`Data.Word8.Base` and `Data.Word8.Primitive` now check. Every other
outcome stays the same across the 2,919 pinned files. The candidate
accepts 602 files, including 557 of 1,187 in the standard library.
Both runs have zero incomplete results. The colocated specification
checks in Agda 2.8.0 and agx.

The formatting inputs are modules with a single definition whose
right-hand side is a quoted run of ASCII bytes. Baseline and candidate
write identical files for both sizes. Each lane and order uses three
warmups and eleven measured processes. The scan harness reads the 8 MiB
source once, scans the same in-memory source eight times, and prints
the sum of the significant token counts. Both executables print 48.
The scan lanes use two warmups and nine measured processes per order.

| Workload | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| Format a 1 MiB literal | 12.06 / 5.03 | 11.95 / 5.13 |
| Format an 8 MiB literal | 63.99 / 9.05 | 64.22 / 9.59 |
| Scan an 8 MiB literal eight times | 465.15 / 28.00 | 465.45 / 28.31 |

Scanning is 16.4–16.6 times faster and executes 439.7–439.8 million
instructions instead of 7.82 billion. Median peak RSS rises from
11.09 to 11.17 MiB. Formatting the 8 MiB literal is 6.7–7.1 times
faster, with instruction count falling from 1.01 billion to about
90.7 million and median peak RSS rising from 13.44 to 13.53 MiB.

For reproduction, the large input begins with
`module quoted_large where`, a blank line, and `value = "`. It then
contains 8,388,608 `b` bytes, a closing quote, and a newline.
`quoted_mib.agda` uses the module name `quoted_mib` and 1,048,576
`a` bytes. Use `agx fmt FILE` for formatting. The scan harness
links the same lexer and source libraries as the CLI.

```ocaml
let () =
  let source =
    In_channel.with_open_bin Sys.argv.(1) In_channel.input_all
    |> Source.of_string
  in
  let iterations = int_of_string Sys.argv.(2) in
  let count = ref 0 in
  for _ = 1 to iterations do
    let tokens = Lex.scan source in
    if Lex.has_errors tokens then failwith "quoted workload failed to scan";
    count := !count + Lex.significant_count tokens
  done;
  Printf.printf "%d\n" !count
```

[Formatting samples](format_samples.csv) and [scanner samples](scan_samples.csv).

Standard library controls use three warmups and fifteen measured
processes per lane and order. Median instructions differ by less than
0.1% and median peak RSS by at most 48 KiB.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.05 / 25.89 | 26.01 / 26.60 |
| `Function.Bundles` | 58.75 / 58.89 | 58.66 / 58.63 |
| `Algebra.Bundles` | 78.39 / 79.43 | 78.31 / 78.76 |

[Standard library samples](stdlib_samples.csv).
