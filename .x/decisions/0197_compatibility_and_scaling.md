# 0197: Measure full Agda compatibility and large-project scaling

Use the upstream language and tools manuals to define the feature surface.
The pinned corpora reveal regressions and common blockers. Owned cases cover
features the corpora do not exercise and preserve rejection behavior with
the pinned upstream oracle. Keep editor, build, and runtime evidence beside
the corresponding operation.

The performance target is at least 10× on equivalent large workloads, with
separate results for checking from source, rechecking with retained state,
and edits. Grow the number of modules, shared dependencies, and declarations
to distinguish a lower constant cost from checking less work as a project
grows. Report median wall time, CPU, allocation, and peak memory when the
runner exposes them. Compare accepted and rejected results before timing.

Remove repeated elaboration first on shared imports. Preserve successful
checks and dependency identity as described in decision 0193. Keep short-lived
scratch local through `stack_` and checked zero-allocation interfaces. Use
`borrow_` where scratch already has a unique owner and a reader needs only a
local view before ownership passes onward. On the pinned compiler, a small
executable probe read a unique mutable record through `borrow_` and then passed
it to a unique consumer. The read passed `-zero-alloc-check all`.

```ocaml
type scratch = { length : int; mutable cursor : int }

let[@zero_alloc] remaining (scratch @ local) = scratch.length - scratch.cursor
let[@zero_alloc] consume (_ @ unique) = ()

let run (scratch @ unique) =
  let count = remaining (borrow_ scratch) in
  consume scratch;
  count

let () = assert (run { length = 5; cursor = 2 } = 3)
```

Keep mutable state on its worker when it never changes owners. Evaluate a
capsule when mutable state has to move between domains. The documented
`Capsule` module is outside the bundled standard library on the pinned switch;
a standalone compile sees it as unbound. Production work in this area must
preserve the existing dependency boundary and measure the cost of handing work
off. Use multicore scheduling for independent work and SIMD or SWAR for measured
byte-processing hotspots, with equivalent scalar behavior at all boundaries.
[OxCaml borrowing](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_07-uniqueness/04-borrow.md) · [OxCaml capsules](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/jane/doc/extensions/_04-parallelism/02-capsules.md)
