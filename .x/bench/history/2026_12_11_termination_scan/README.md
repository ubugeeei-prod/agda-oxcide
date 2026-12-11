# Termination scan for functions without group calls

[Decision 0297](../../../decisions/0297_skip_termination_walk_without_group_calls.md)
avoids reconstructing case-branch environments when the checked tree
contains neither a group reference nor a metavariable.

Both release builds check the same function with 48 Boolean arguments
and 49 clauses. The number of unrelated outer natural
number parameters varies. The baseline is `57d3f1b`. Both builds use
OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.
Hyperfine takes five fresh-process samples after two warmups in each order.

| Outer parameters | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| ---: | ---: | ---: |
| 128 | 10.65 / 8.24 | 10.93 / 7.47 |
| 1,024 | 122.82 / 13.37 | 122.34 / 12.84 |
| 4,096 | 1,744.79 / 63.72 | 1,737.30 / 64.81 |

At 4,096 parameters, fresh checks are 26.8–27.4× faster. Retired
instructions fall from about 11.24 billion to 628 million per process.
CPU medians fall from 1.736–1.740 seconds to 62–63 milliseconds. Median
peak RSS is 32.22–32.28 MiB across the two orders and two builds.

[Scaling samples](scaling_samples.csv)

## Standard-library controls

The outcome of every module is unchanged in the 2,919-module pinned
corpus. All 755 previously accepted modules still check. The run has
zero incomplete results.

Each order takes fifteen fresh-process samples after three warmups.
Median instructions drop by 0.04–0.07% on `Data.Nat.Base`, 0.19–0.20%
on `Function.Bundles`, and 0.11% on `Algebra.Bundles`.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.79 / 26.32 | 26.78 / 26.80 |
| `Function.Bundles` | 59.32 / 58.50 | 59.32 / 58.79 |
| `Algebra.Bundles` | 79.48 / 79.29 | 78.86 / 79.02 |

[Standard-library samples](stdlib_samples.csv)

## Workload

Run this generator with `ocaml generate.ml 4096 > refinement_scope4096.agda`.
Use 128 or 1024 in both places for the smaller inputs. Time fresh processes
running `agx check refinement_scope4096.agda`.

```ocaml
let () =
  let outer = int_of_string Sys.argv.(1) in
  let width = 48 in
  Printf.printf "{-# OPTIONS --safe --without-K #-}\n";
  Printf.printf "module refinement_scope%d where\n" outer;
  print_endline "open import Agda.Builtin.Bool using (Bool; true; false)";
  print_endline "open import Agda.Builtin.Nat renaming (Nat to ℕ)";
  Printf.printf "module Work (%s : ℕ) where\n"
    (String.concat " " (List.init outer (Printf.sprintf "n%d")));
  Printf.printf "  choose : %s\n"
    (String.concat " → " (List.init width (fun _ -> "Bool") @ [ "ℕ" ]));
  for selected = 0 to width do
    let patterns = List.init width (fun index ->
      if index < selected then "false"
      else if index = selected then "true"
      else "_") in
    Printf.printf "  choose %s = %s\n" (String.concat " " patterns)
      (if selected = width then "n1" else "n0")
  done
```
