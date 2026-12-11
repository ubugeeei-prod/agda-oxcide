# Universe level quotation

Base revision `9c02d65`. Native release builds used OxCaml `5.4.0-ox9`
and Dune 3.22.2 on an Apple M5 running macOS arm64.

Quote the same level one million times and compare each quoted term
with a separately constructed expected term. The level has constant
two and three atoms with offsets three, one, and zero. The probe
checks the association and order of the resulting maximum.

| Revision | Allocated heap bytes | Bytes per quote |
| --- | ---: | ---: |
| Baseline | 648,000,080 | 648 |
| Single-pass maximum construction | 528,000,080 | 528 |

Each probe includes 80 bytes of measurement overhead. To reproduce,
link a release executable against `agx-semantics.term` and
`agx-semantics.eval` and keep the level and expected term outside the
allocation measurement.

```ocaml
open Term

let () =
  let st = create () in
  let var n = VRigid (n, []) in
  let level = VLevel (2, [ (var 0, 3); (var 1, 1); (var 2, 0) ]) in
  let zero = Def level_zero in
  let suc a = App (Def level_suc, a) in
  let join a b = App (App (Def level_max, a), b) in
  let expected =
    join
      (join (join (suc (suc zero)) (suc (suc (suc (Var 2))))) (suc (Var 1)))
      (Var 0)
  in
  let before = Gc.allocated_bytes () in
  for _ = 1 to 1_000_000 do
    let term = Eval.quote st 3 (Sys.opaque_identity level) in
    if term <> expected then failwith "wrong quoted maximum"
  done;
  Printf.printf "%.0f\n" (Gc.allocated_bytes () -. before)
```

The release CLI checked `Data/Nat/Properties.agda`,
`Function/Bundles.agda`, and `Algebra/Bundles.agda` with
`check --jobs 1 --diagnostics compact --color never --include <stdlib/src>`.
All runs agreed on output and exit status. The standard library was
pinned to `2a5a0dec0a3cb5c87468ce101388a513d39dbf10`.

Across 24 paired blocks with balanced shuffled order, the median
wall time was 273.20 ms before and 272.18 ms after. The median paired
change was +0.33 ms with a 95% bootstrap interval of −3.11 to +0.95 ms.

[Paired samples](paired.csv)
