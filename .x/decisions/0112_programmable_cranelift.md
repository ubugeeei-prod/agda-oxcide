# 0112: share one programmable Cranelift path for JIT and objects

The native backend starts with a bounded OxCaml command builder and one foreign
call per module. Commands correspond to Cranelift instructions, blocks, and
function declarations; they are passed in memory and never written as an
intermediate language or textual IR. Rust adapts these commands to Cranelift.
Agda runtime decisions belong to the future OxCaml lowering.

Both object generation and JIT use the same verified builder. The initial
internal API supports I64 arithmetic, comparisons, calls, and block arguments.
It does not make `agx build` or `agx run` available, and it does not evaluate a
source entry point during checking as a substitute for native compilation.

Foreign ownership is explicit: copy once before releasing the OCaml domain
lock, catch Rust panics, root native output ownership across OCaml allocations,
and free executable memory on every Rust exit path. The JIT accepts internal
terminating programs; source lowering must provide runtime budgets first.

Pin all six direct Cranelift crates to 0.134.0, compatible with the development
shell's Rust 1.95. Cargo.lock fixes transitive versions and checksums. Retain the
resolved graph's license notices beside the adapter. Rust/Cargo join the Nix
development environment but are not runtime subprocess dependencies.
The owned `x` task keeps Cargo artifacts in `.tools/cranelift` so Dune's cleanup
does not discard the dependency build between library and test actions.

Cargo requires the conventional `Cargo.toml` and `Cargo.lock` filenames. The
filename verifier allows exactly these two names in this crate directory,
without relaxing naming elsewhere. Other authored filenames remain lowercase.

The colocated safe Agda specification proves the buffer reservation and branch
model. Machine-code and FFI tests are additional evidence, not a claim of native
refinement. No performance advantage is claimed before measurement.
