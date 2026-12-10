# 0113: retain native build artifacts and check Rust formatting

The same Blacksmith x64 and ARM64 verification jobs now restore Cargo's registry
and `.tools/cranelift`. Cache keys include architecture, both Cargo manifests,
and the pinned Nix environment. Only successful main pushes save cache entries;
pull requests may restore but cannot publish these shared caches.

Cargo still builds with `--locked`, and Dune still tracks the bridge source and
manifests. A cache hit never skips tests or the Cranelift verifier. The owned
task sets an absolute cache path in each child's environment; it does not mutate
the parent's environment. Direct Dune invocations keep a local fallback.

Add rustfmt to the pinned development shell and run its check before native
builds in `./x check` and `./x test`. Rust source has the same formatting gate as
OxCaml. Rust/Cargo/rustfmt are build tools, never runtime subprocesses of agx.

Local validation includes the complete `./x check`. Workflow execution remains
a separate check on the exact pushed commit for both Blacksmith architectures.
No CI speedup is claimed until cold and cache-hit runs are measured.
