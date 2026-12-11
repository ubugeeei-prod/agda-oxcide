# Direct slot lookup in recursive case branches

[Decision 0300](../../../decisions/0300_look_up_recursive_branch_slots_directly.md)
uses an array local to the branch environment refresh. Each bare variable
is looked up in constant time. Other values still go through evaluation.

Both release builds check the same recursive function with 50 clauses,
under the stated number of outer natural number parameters. The baseline
is `8d6fc01`. Both builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an
Apple M2 Max with macOS 26.6.2. Each order uses two warmups and five
fresh-process samples.

| Outer parameters | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| ---: | ---: | ---: |
| 128 | 13.01 / 12.13 | 13.26 / 12.28 |
| 1,024 | 171.57 / 105.98 | 172.04 / 103.88 |
| 4,096 | 2,359.02 / 1,230.90 | 2,333.38 / 1,233.04 |

At 4,096 parameters, fresh checks are 1.89–1.92× faster, with about
36.5% fewer retired instructions. Median peak RSS is 84.08–84.09 MiB in
both builds. Every outcome in the 2,919-module pinned corpus is identical.

[Scaling samples](scaling_samples.csv)

## Standard-library controls

Each order uses three warmups and fifteen samples. Median instruction
counts change by less than 0.08% on all three controls.

| Module | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| --- | ---: | ---: |
| `Data.Nat.Base` | 26.88 / 26.61 | 26.51 / 27.02 |
| `Function.Bundles` | 58.86 / 59.36 | 58.62 / 58.21 |
| `Algebra.Bundles` | 79.43 / 79.71 | 79.22 / 79.24 |

[Standard-library samples](stdlib_samples.csv)

## Workload

Run this generator with `ocaml generate.ml 4096 > recursive_scope4096.agda`.
Use 128 or 1024 in both places for the smaller inputs. Time fresh processes
running `agx check recursive_scope4096.agda`.

```ocaml
let () =
  let outer = int_of_string Sys.argv.(1) in
  let width = 48 in
  Printf.printf "{-# OPTIONS --safe --without-K #-}\n";
  Printf.printf "module recursive_scope%d where\n" outer;
  print_endline "open import Agda.Builtin.Bool using (Bool; true; false)";
  print_endline "open import Agda.Builtin.Nat renaming (Nat to ℕ)";
  Printf.printf "module Work (%s : ℕ) where\n"
    (String.concat " " (List.init outer (Printf.sprintf "n%d")));
  Printf.printf "  choose : ℕ → %s\n"
    (String.concat " → " (List.init width (fun _ -> "Bool") @ [ "ℕ" ]));
  for selected = 0 to width - 1 do
    let patterns = List.init width (fun index ->
      if index < selected then "false"
      else if index = selected then "true"
      else "_") in
    Printf.printf "  choose _ %s = n0\n" (String.concat " " patterns)
  done;
  let tail = String.concat " " (List.init width (fun _ -> "false")) in
  Printf.printf "  choose zero %s = n1\n" tail;
  Printf.printf "  choose (suc fuel) %s = choose fuel %s\n" tail tail
```
