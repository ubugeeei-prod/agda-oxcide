# Emit checked host objects

`agx build object FILE` uses the same checked entry and bounded scalar
lowering as `agx run` and `agx dump clif`. It writes the finished host
object to binary stdout. The Cranelift bridge verifies the function and
emits the public C ABI symbol `agx_entry`, taking no arguments and
returning a signed 64-bit integer. Boolean results use zero or one.

The executable owns byte publication. The lowering adapter returns the
entire artifact or a typed error and checks the 1 MiB publication limit.
Source, typing, and lowering budgets still apply before emission.

The CLI test builds the artifact with an empty search path, links it into
a separate C program, and executes the linked entry. The unit cases
exercise the exact byte boundary for both result types. The Agda model
proves the publication rule at and above the byte limit.

On the pinned development builds, a 42-valued natural produced a
byte-identical 352-byte object in twelve fresh processes. Twelve alternating
`agx run` pairs produced identical output, with median retired instructions
of 38.77 million before and 39.20 million after. Median peak RSS was
7.72 MiB before and 7.80 MiB after. Other builds were active during collection.
[Samples](../bench/history/2026_12_11_native_object_cli/samples.csv)
