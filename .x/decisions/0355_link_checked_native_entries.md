# Link checked native entries

`agx build -o OUTPUT FILE` uses the same checked entry and lowering limits as
`agx run`. The lowered host object carries its result kind so the C entry
point can print the value using the correct representation.

The CLI root owns the host compiler invocation and its files. It links in a
private directory beside the destination and publishes with a hard link after
the compiler exits successfully. Publication fails if the destination exists.
Requiring an explicit, new output path protects existing files and lets two
builds targeting the same name fail or succeed without a partial executable.

The CLI tests execute true, false, and natural arithmetic as standalone
programs and compare their output with the JIT. They also cover existing
outputs, unsupported entries, and a missing host toolchain.

The publication specification in `agx.agda` models the atomic link decision.
It proves that a failed link leaves an empty destination empty and that a
second publication preserves the first executable. A native test starts two
builds with different results at the same destination, runs the winner, and
checks that both private directories were removed.
