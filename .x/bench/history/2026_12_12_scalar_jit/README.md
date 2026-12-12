# Closed scalar JIT

Compare the Cranelift `agx run` at `b18ce99b` with the split backend on the
same checkout, pinned OxCaml 5.4.0+ox, Dune dev profile, macOS arm64.
Both executables check fresh source from standard input on each invocation.
They share the same compiler flags and checking implementation.

| Input | Old median ms | Split median ms |
| --- | ---: | ---: |
| Builtin Nat `6 * 7` | 6.120 | 5.750 |
| Binary Bool selector applied to `false true` | 5.629 | 5.260 |
| Nat alias chain at exactly 256 visits | 7.509 | 7.099 |

Nine pairs alternate which executable runs first. Each sample is the average
wall time for twelve fresh processes, including startup, checking, lowering,
code generation, execution, release, and output capture. Every timed invocation
had identical stdout, stderr and status. This is a local end-to-end sample on
a shared machine. [Raw pairs](timings.csv)

Outside timing, 14 CLI inputs matched the old executable byte for byte,
including max_int, an overflowing intermediate later multiplied by zero, a
postulate, a trailing goal, a missing entry, and the 256/257 visit boundary
for both result types.
