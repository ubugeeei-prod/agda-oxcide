# Run a checked native main

`agx run FILE` and `agx run -` use the existing source reader, import loader,
and typing budgets. Run and CLIF inspection share the exact top-level `main`
lookup, the checked Bool and Nat admission in `Lower`, and the diagnostic
mapping. `Lower` owns the admitted program. Its underlying lowerers still
expand only supported earlier definitions and keep the 256-visit and
8,192-command-word limits. The CLI cannot supply raw builder commands.

Execution verifies the lowered zero-argument function, calls it through the
existing Cranelift JIT ABI, and releases its machine code before publishing
the result. Stdout receives `true`, `false`, or a decimal Nat followed by a
newline. Each value yields status 0. Rejected source or native entries yield
status 1, usage errors 2, resource exhaustion 3, I/O failures 4, and backend
failures 70. The command owns publication through the existing output effect.

The colocated models specify type selection, the returned scalar, publication
after successful checking and lowering, and the success status for each
scalar representation. Native tests exercise execution, dumping, and a
second execution from the same admitted program. CLI tests withhold results
for a later unsolved goal, a recursive checked definition, a postulate, and
a natural outside the representation. File and stdin tests cover successful
output, unavailable `PATH`, exact and one-below byte limits, a zero typing
budget, and visits 256 and 257. The existing official CLIF baselines also
exercise the shared lowering.

## Performance

The pinned OxCaml release executable ran on Apple M5 Pro. Each mode read
the same source from disk and wrote its output to a sink. Nine batches
alternated the command order. Each batch used 20 processes for one Nat
definition or six for a module with 512 definitions. Both programs compute
42; the harness checked that value and the CLIF function header before timing.
CPU time includes child user and system time. Wall time includes startup.

| Source | Command | Median CPU ms | Median wall ms |
| --- | --- | ---: | ---: |
| One definition | `check` | 6.35 | 10.02 |
| One definition | `dump clif` | 6.58 | 10.08 |
| One definition | `run` | 6.67 | 10.14 |
| 512 definitions | `check` | 8.26 | 11.83 |
| 512 definitions | `dump clif` | 8.60 | 12.90 |
| 512 definitions | `run` | 8.51 | 11.19 |

These are end-to-end measurements of the current executable. The CPU ranges
overlap across modes. The run launches a fresh process and checks and lowers
the program each time. It releases the JIT code before exiting.
