# Snapshot the intermediate representations

Inspect each representation at its owning boundary. The front end projects
the lossless token tree and the concrete syntax built over it. Rejected
parses still expose the retained tokens and report a rejection. The semantic
dump reads the accepted checker's environment in declaration order. The
backend dump reads Cranelift function layout, signatures, and SSA data after
the same builder and verifier used for native compilation.

Each text document opens with `agx-ir STAGE v1`. The stage owns its fields and
escaping rules. Dumps describe spans, symbol names, and local layout order so
reviewers can see a change in the representation. The format is for inspection
and byte-for-byte regression tests. The passes continue to share their in-memory
representations and the Cranelift builder API. Rendering requires an explicit
request and uses bounded traversal and output.

Keep baselines beside the renderers. Normal tests compare the bytes. Collect
changed baselines and inspect the resulting proposals with the owned runner.

```sh
./x snap test @agda-oxcide/syntax/dump/runtest @agda-oxcide/semantics/dump/runtest @agda-oxcide/native/runtest
./x snap review
```

Use a separate format version for a change to the dump contract.

The Cranelift fixture constructs its program through the shipped builder API.
A single source fixture spanning all three representations becomes possible
when the checked Agda lowering is implemented. The colocated safe Agda
specifications cover the stated format and request laws. Native snapshot tests
exercise the compiled implementations.

[Ordinary check measurements](../bench/history/2026_12_10_ir_dump_check/README.md)
record instruction counts, resident size, and exact output comparisons before
and after the dump commands were linked into the CLI.
