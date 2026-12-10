# Snapshot the intermediate representations

Inspect each representation at its owning boundary. The front end projects
the lossless token tree and the concrete syntax built over it. Rejected
parses still expose the retained tokens and report a rejection. The semantic
dump reads the accepted checker's environment in declaration order. The
backend passes verified functions to Cranelift's official CLIF writer after
the same builder and verifier used for native compilation.

These are human-readable dumps for inspection and regression review. The
agda-oxcide renderers open with `agx-ir STAGE vN` and define their own fields
and escaping. Cranelift output follows the pinned library's CLIF syntax.
Passes and tool integrations use typed, in-memory APIs. Rendering requires
an explicit request and uses bounded traversal and output.
[Cranelift IR reference](https://github.com/bytecodealliance/wasmtime/blob/main/cranelift/docs/ir.md)

Keep baselines beside the renderers. Normal tests compare the bytes. Collect
changed baselines and inspect the resulting proposals with the owned runner.

```sh
./x snap test @agda-oxcide/syntax/dump/runtest @agda-oxcide/semantics/dump/runtest @agda-oxcide/native/runtest
./x snap review
```

Version tags identify agx renderer revisions. Review changed outputs as
snapshots, including CLIF changes when updating the Cranelift pin or the
native builder.

The Cranelift fixture constructs its program through the shipped builder API.
A single source fixture spanning all three representations becomes possible
when the checked Agda lowering is implemented. The colocated safe Agda
specifications cover the stated format and request laws. Native snapshot tests
exercise the compiled implementations.

[Ordinary check measurements](../bench/history/2026_12_10_ir_dump_check/README.md)
record instruction counts, resident size, and exact output comparisons before
and after the dump commands were linked into the CLI.
