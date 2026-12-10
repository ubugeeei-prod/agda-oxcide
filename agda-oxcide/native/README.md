# Native code

`Cranelift` batches Cranelift builder operations in memory. One foreign call compiles
one module, either to executable JIT memory or a host object exporting
`agx_entry`. Both routes use the same builder and always run the Cranelift
verifier. The initial API exposes I64 constants, arithmetic, comparisons,
direct calls, block parameters, and branches. This is a backend foundation;
the source compiler and CLI do not use it yet.

`Cranelift.dump` renders the same verified functions before code generation.
Its `agx-ir cranelift v1` format uses declaration order for functions and
Cranelift layout order for blocks and instructions. It records symbols,
signatures, typed SSA definitions, operands, immediates, and branch target
arguments. The renderer caps output at 1 MiB and returns an error on
overflow. JIT and object emission consume the verified functions directly.

The checked-in `cranelift.snap` covers a comparison, a conditional, jumps
carrying SSA arguments to a merge block, and a direct call. To review a
change from the repository root, run
`./x snap test @agda-oxcide/native/runtest` to stage it and
`./x snap review agda-oxcide/native/cranelift.snap` to inspect it. Publish
reviewed bytes with `./x snap accept agda-oxcide/native/cranelift.snap`.

The command buffer carries actual Cranelift operations and indices. It is not
an additional optimizing language, a persisted cache, or a textual IR format.
OxCaml owns construction and limits; Rust adapts the commands to the Cranelift
API. No Agda evaluation or erasure happens in Rust.

The C boundary copies the bounded word array once before releasing the domain
lock. Rust receives no OCaml pointers. A rooted custom block owns the native
response across OCaml allocation failures; its finalizer uses the paired Rust
release function. Rust catches panics before returning through C, and the JIT
owner releases executable memory on success, error, and unwinding. Independent
calls share no mutable module state. As with the rest of the native process,
allocator exhaustion can abort Rust rather than returning a language diagnostic.

The internal JIT API assumes the supplied program terminates. It exposes no
arbitrary external symbols or memory access. Runtime fuel and stack limits
must be emitted by the source lowering before this API handles user programs.
Construction is capped at one million words, 4096 functions, 4096 blocks per
function, and 64 parameters per function or block. These are initial bounds,
not evidence that adversarial compilation has constant memory or time.

`cranelift.agda` proves capacity, branch, and snapshot publication laws for
the model. Native tests exercise machine-code execution, object and snapshot
output, verifier failures, boundaries, and concurrent ownership at the
implementation boundary.

The six direct Rust dependencies are exact Cranelift 0.134.0 pins. Cargo's lock
file fixes their complete dependency graph and registry checksums. No additional
Rust convenience dependencies are declared. See
[the retained notices](cranelift/notices.md) before redistributing linked code.
The installed native package carries those notices with the project license.
Cargo and Rust are development dependencies; installed OCaml libraries link the
adapter statically and never invoke Cargo or Rust at runtime.
