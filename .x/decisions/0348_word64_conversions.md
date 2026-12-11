# Word64 conversions

The embedded `Agda.Builtin.Word` module defines its public type through a
private typed primitive and binds it with `BUILTIN WORD64`. The elaborator
checks both conversion signatures against the active Word64 and Nat
bindings. This follows the existing treatment of Char and String in safe
modules. [Upstream machine words](https://agda.readthedocs.io/en/v2.8.0/language/built-ins.html#machine-words)

The kernel stores a Word64 literal in two unsigned 32-bit limbs held in
tagged integer fields. Equality and ordering use both limbs, and the
checked HIR prints the unsigned value. Converting a supported Nat to a
word preserves its value. Converting a word back checks its upper limb
against the Nat bound before reconstructing the result. Out-of-range
natural literals still produce resource diagnostics. Blocked conversions
resume when their input metavariables are solved.

The pinned layout probe found that a tagged two-limb constructor
allocates 24 bytes and survives Marshal. An unboxed mixed block uses
16 bytes and the pinned Marshal rejects it. A boxed int64 under a variant
uses 40 bytes. The checked-import cache keeps its existing encoding.
[OxCaml unboxed layouts](https://oxcaml.org/documentation/unboxed-types/intro/) · [Probe and CLI measurements](../bench/history/2026_12_11_word64_conversions/README.md)

`eval.agda` checks closed round trips at zero, on either side of a limb
boundary, and at the largest supported Nat on 64-bit hosts. The executable
tests exercise overflow refusal, blocked inputs, unsigned printing and
comparison, and checked-import restoration. The pinned
`Data.Word64.Base` fixture checks all four definitions with agx and Agda
2.8.0. `Data.Word64` itself reaches the unresolved
`Agda.Builtin.Word.Properties` import.
