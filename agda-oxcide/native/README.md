# Native code

`Cranelift` batches Cranelift builder operations in memory. One foreign call compiles
one module, either to executable JIT memory or a host object exporting
`agx_entry`. Both routes use the same builder and always run the Cranelift
verifier. The initial API exposes I64 constants, arithmetic, comparisons,
direct calls, block parameters, and branches. `agx run FILE` and
`agx dump clif FILE` share the checked `main` selection and `Lower` admission.
Run verifies and executes the bounded function, then releases its machine code.
The dump verifies the same lowered computation and writes official CLIF for
inspection.

`agx build -o OUTPUT FILE` uses the same checked entry to emit a host object.
The CLI links it with a small C entry point using `cc` on `PATH`. The
resulting program prints the same value as `agx run FILE`. It runs as a
normal host executable with the platform C runtime. The CLI publishes the
file after the link succeeds and requires a new output path.

`Lower_bool` lowers closed, zero-argument computations from checked HIR into
one native function. It encodes the checked builtin Boolean constructors as
zero and one. Earlier closed definitions and saturated unary or binary Boolean
selectors are expanded inline. Result expressions can use their bound
parameters, Boolean constructors, and earlier selectors. A case tree can bind
another argument after splitting on one already in scope. Each exhaustive split
produces Cranelift branches and a typed merge. The resulting function has only
forward edges and returns either zero or one.

Lowering shares 256 visits across application nodes, expressions in every branch,
and any splits beyond the first in a call. Each visit adds at most 25 command
words, and the entry and return use at most 15 further words. The native builder
is capped at 8,192 words. The private result supports JIT execution, host object
emission, and inspection through Cranelift's human-readable dump. The emitted
object exports `agx_entry` with the same zero-argument I64 calling convention.
`lower_bool.agda` models Boolean representation, branch selection, and unary
and binary composition. Native tests link and execute objects for both results
proved by the checked reference computations.

`Lower_nat` lowers closed definitions of builtin Nat with literals, zero,
successor, earlier closed aliases, and the checked addition, subtraction, and
multiplication builtins. Lowering keeps each SSA value beside its exact natural
magnitude. It uses the checker's addition and multiplication guards and refuses
an intermediate outside `[0, max_int]` before it can wrap. Subtraction
truncates at zero. The native result uses the zero-argument I64 ABI, with
256 expression visits and at most 8,192 command words. `lower_nat.agda` models
the exact result and bounds every accepted intermediate. Native tests execute
Cranelift arithmetic and link the emitted objects independently.

`lower.agda` models the emitted code as SSA values over a wrapping machine
word, with each Boolean split a branch to two blocks that jump to a join
parameter. It proves that the code `Lower_nat` emits returns the
evaluator's value whenever every emitted sum and product fits a bound below
the word size, and that the code `Lower_bool` emits returns the evaluator's
value for inlined selectors. `lower_test.ml` lowers and runs every
enumerated small Bool and Nat program, each checked against the evaluator
by `refl`.

`Lower_entry` holds the steps both lowerings share. It reads earlier checked
definitions, raises their refusals, reserves the zero-argument entry, and
reports Cranelift failures from execution, object emission, and dumps.

`Cranelift.dump` produces a human-readable CLIF dump for inspection and
snapshot review. The pinned Cranelift writer controls the formatting and
preserves the verified functions' symbols, signatures, and host calling
convention. The dump is limited to 1 MiB. Integrations and production
compilation use the in-memory builder API.
[Cranelift IR reference](https://github.com/bytecodealliance/wasmtime/blob/main/cranelift/docs/ir.md)

The Apple AArch64 and System V baselines cover a comparison, a conditional,
jumps carrying SSA arguments to a merge block, and a direct call. The
test matches the complete CLIF snapshot for the host calling convention.
The System V baseline was generated with Cranelift's Linux AArch64 target.
From the repository root, run `./x snap test @agda-oxcide/native/runtest`
to stage a change and `./x snap review` to inspect it. Publish the reviewed
snapshot with `./x snap accept PATH`.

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
