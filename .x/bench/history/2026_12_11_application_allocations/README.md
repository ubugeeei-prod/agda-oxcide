# Application evaluation allocations

Base revision `64d247678041067f2bb3e808a9b2624c1f536772`.
Native release builds used OxCaml `5.4.0-ox9` and Dune 3.22.2
on an Apple M5 with ten cores and macOS 26.6.2 arm64.

## Kernel

The native probe called the evaluator one million times for each of a
two-argument axiom and a builtin natural addition. Each run checked the
actual result and accumulated a checksum. The fixed 80-byte measurement
overhead appears in both runs.

| Application | Checksum | Baseline heap bytes | Candidate heap bytes | Saved per call |
| --- | ---: | ---: | ---: | ---: |
| Neutral global | 1,725,000,000 | 184,000,080 | 160,000,080 | 24 B |
| Builtin addition | 42,000,000 | 128,000,080 | 112,000,080 | 16 B |

To reproduce, build the following as an executable with Dune libraries
`agx-semantics.eval` and `agx-semantics.term` in the release profile.
Run once with `neutral 1000000` and once with `builtin 1000000`.

```ocaml
open Term

let () =
  let count = int_of_string Sys.argv.(2) in
  let st = create ~max_steps:max_int () in
  let type_ = Sort (Universe (Def level_zero)) in
  let definition =
    match Sys.argv.(1) with
    | "neutral" -> Axiom
    | "builtin" ->
        Function
          { tree = Some (Bind (Bind (Body (Var 0))));
            constant = None;
            builtin = Some Nat_plus }
    | _ -> invalid_arg "expected neutral or builtin"
  in
  let id =
    add_global st ~name:Sys.argv.(1) ~type_
      ~type_value:(Eval.eval st [] type_) definition
  in
  let term = App (App (Def id, Lit (Nat 17)), Lit (Nat 25)) in
  let bytes = Gc.allocated_bytes () in
  let mutable checksum = 0 in
  for _ = 1 to count do
    let result =
      match Eval.eval st [] (Sys.opaque_identity term) with
      | VDef (target, [ EApp (VLit (Nat right)); EApp (VLit (Nat left)) ])
        when target = id -> (100 * left) + right
      | VLit (Nat result) -> result
      | _ -> failwith "wrong evaluation result"
    in
    checksum <- checksum + result
  done;
  Printf.printf "%d %.0f\n" checksum (Gc.allocated_bytes () -. bytes)
```

## Release CLI

Each workload used 16 paired blocks with balanced shuffled order. Every
run agreed on stdout, stderr, and exit status. Median paired changes and
95% percentile bootstrap intervals are in milliseconds.

| Inputs | Jobs | Baseline median | Candidate median | Paired change [95% interval] |
| --- | ---: | ---: | ---: | ---: |
| `Data.Nat.Base` | 1 | 12.91 | 12.98 | −0.05 [−0.13, +0.12] |
| Three standard-library modules | 1 | 271.56 | 270.39 | −1.02 [−2.95, +0.86] |
| 46 standard-library roots | 8 | 614.82 | 615.30 | +1.34 [−3.77, +5.48] |

Hyperfine 2.0.0 ran three warmups and twelve invocations per binary for
the one- and three-module cases. The three-module case averaged
4,847.2 million retired instructions before and 4,814.7 million after,
with 114.1 MiB peak RSS in both builds. An additional comparison matched
all diagnostics and exit statuses for 18 combinations of source and step
budget, including the owned ill-typed fixture.

Run `agx check --diagnostics compact --color never --include <stdlib/src>`
with the job count shown in the table. The three modules are
`Data/Nat/Properties.agda`, `Function/Bundles.agda`, and
`Algebra/Bundles.agda` in that order. The parallel case uses the
[ordered list of 46 roots](../2026_12_11_parallel_stdlib_roots/roots.txt).
The standard-library revision is
`2a5a0dec0a3cb5c87468ce101388a513d39dbf10`.

[Paired wall samples](paired.csv) · [Hyperfine samples](hyperfine.csv)
