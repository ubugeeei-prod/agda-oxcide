# Generalization dependency ordering

Compare release builds of `375a9e9` and that revision with
[decision 0214](../../../decisions/0214_generalization_dependency_order.md).
Both use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max with macOS 26.6.2.

The generated function has an argument at each independently generalized
type and returns its first argument. Each type introduces a hidden
universe level of its own. Save this generator as `generate.ml`, run
`ocaml generate.ml OUTPUT_DIRECTORY`, and check each generated source.

```ocaml
let generate directory capacity =
  let name = Printf.sprintf "generalization_level%d" capacity in
  let path = Filename.concat directory (name ^ ".agda") in
  Out_channel.with_open_text path @@ fun output ->
  Printf.fprintf output "{-# OPTIONS --safe #-}\nmodule %s where\n\n" name;
  Printf.fprintf output "open import Agda.Primitive using (Level)\n\n";
  Printf.fprintf output "variable level : Level\n";
  for index = 1 to capacity do
    Printf.fprintf output "variable Type%d : Set level\n" index
  done;
  Printf.fprintf output "\nfirst :";
  for index = 1 to capacity do
    Printf.fprintf output " Type%d →" index
  done;
  Printf.fprintf output " Type1\nfirst firstValue";
  for _ = 2 to capacity do
    Printf.fprintf output " _"
  done;
  Printf.fprintf output " = firstValue\n"

let () =
  match Array.to_list Sys.argv with
  | [ _; directory ] -> List.iter (generate directory) [ 8; 64; 256; 512 ]
  | _ -> invalid_arg "generate.ml takes the output directory"
```

All 2,919 pinned corpus outcomes match across both builds, with 428
accepted files. Both builds report one checked definition on each
generated workload. Their HIR dumps match for the 64-type case.
Agda 2.8.0 also accepts the 512-type source.

Fresh-process Hyperfine 2.0.0 timings use two warmups and nine samples per
lane in forward and reverse order. Each pair gives baseline and candidate
median wall time in ms.

| Types | Forward | Reverse |
| ---: | ---: | ---: |
| 8 | 4.85 / 4.84 | 4.74 / 4.85 |
| 64 | 15.98 / 8.36 | 16.02 / 8.59 |
| 256 | 619.82 / 165.24 | 619.82 / 165.26 |
| 512 | 4,832.17 / 1,254.73 | 4,833.83 / 1,255.07 |

At 512 types, the candidate uses 3.85× less wall time and about 4.94×
fewer instructions. The median CPU time falls from 4.83 to 1.25 seconds.
Median peak RSS changes from 16.875 to 16.922 MiB.

[All 144 scaling samples](scaling_samples.csv)

Three accepted standard library roots served as controls, with three
warmups and 15 samples in each order. Median instruction counts fall
by 0.36–0.41% on `Data.Nat.Base` and 0.49–0.51% on `Function.Bundles`.
They rise by 0.52–0.53% on `Algebra.Bundles`. Median peak RSS on
`Function.Bundles` rises from 26.05 to 26.48 MiB in both orders.

[All 180 standard library samples](stdlib_samples.csv)
