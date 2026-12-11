# Embed Agda.Builtin.IO

`IO.Primitive.Core` imports `Agda.Builtin.IO`, which agx did not embed.
Twenty-eight stdlib modules stopped at "module not found" there.

The embedded module is upstream's source, verbatim (MIT license):

```agda
postulate IO : ∀ {a} → Set a → Set a
{-# POLARITY IO ++ ++ #-}
{-# BUILTIN IO IO #-}
```

- **`BUILTIN IO`.** Type checking never runs an action, so binding the
  postulate only records which one it is. Pinned Agda 2.8.0 checks the
  name against `Set → Set` after it inserts hidden arguments. It accepts
  both `Set → Set` and `∀ {a} → Set a → Set a`, rejects `Set` with
  `UnequalTerms`, and rejects a datatype with `BuiltinMustBePostulate`.
  agx accepts the same two shapes and rejects the others.
- **`POLARITY`.** Only the embedded module may use it. agx accepts it
  there and ignores it. The positivity checker then treats the arguments
  of `IO` as unknown occurrences. So agx can reject a datatype such as
  `data D : Set where c : IO D → D`, which Agda accepts. It never accepts
  more than Agda does. Elsewhere `POLARITY` stays unsupported.

Evidence: `pragmas` tests cover the import under `--safe`, both accepted
types, and the two rejections. The feature cases `ch19_built_ins/ex37`
and `ex38` and `ch50_foreign_function_interface/ex05`, `ex09`, and `ex11`
now match Agda. The stdlib sweep gained 14 modules, among them
`IO.Primitive.Core` and the `System.*.Primitive` modules, with no
regressions. Most of the other IO modules stop at `IO.Base`'s
`NON_TERMINATING` pragma, which agx does not support yet.

Open: `NON_TERMINATING` blocks 19 IO modules. The positivity checker
would need a per-postulate polarity to accept `IO` in strictly positive
positions.
