# Dump checked CLIF from agx

`agx dump clif FILE` checks the entire source with the normal loader, source
limits, and typing budget. It then resolves the exact top-level `main` in
that source module. The file path supplies the module name for a headerless
source, including `-` for standard input. Imports and nested namespaces keep
their own qualified names.

`Clif_dump` dispatches by the checked entry type to the existing bounded
Boolean or Nat lowering. Its output comes from Cranelift's official in-memory
writer after verification. The CLI publishes that complete buffer through the
existing output effect. `--max-dump-bytes` bounds publication, and the writer
independently limits the buffer to 1 MiB. Native rejection is status 1,
exhaustion is status 3, and a backend failure is status 70. Each failure
withholds stdout. The installed `agx` package carries the Cranelift notices
beside its own license.

The colocated safe models specify checked publication, supported dispatch,
and the exact output limit. The executable tests cover Boolean branches,
natural arithmetic, stdin, an unavailable `PATH`, imported and nested names,
unchecked declarations, representation refusal, and output and lowering
limits. The Apple AArch64 and System V snapshots preserve complete official
CLIF, including each calling convention. The System V snapshot used the
pinned writer and verifier with the Linux AArch64 target selected on Apple
Silicon. The two dumps differ in their function headers.

## Performance

Apple M5 Pro, pinned OxCaml 5.4.0+ox, release `-O3`. The harness compared
standalone executables from `f102778` and this change, used identical source
paths, and verified that `check` produced identical output. Nine batches ran
the commands in alternating order. Each batch ran 20 processes for a single
Nat definition or six for a source with 512 definitions. CPU time includes
each child's user and system time. Wall time includes process startup.

| Workload | Command | CPU ms | Wall ms |
| --- | --- | ---: | ---: |
| One definition | Previous `check` | 5.82 | 8.32 |
| One definition | Current `check` | 5.98 | 9.09 |
| One definition | Current `dump clif` | 6.36 | 8.78 |
| 512 definitions | Previous `check` | 7.53 | 10.15 |
| 512 definitions | Current `check` | 7.89 | 10.63 |
| 512 definitions | Current `dump clif` | 8.20 | 10.57 |

Median `check` CPU increased by 2.8% and 4.7%, with overlapping sample ranges.
A first wall-only run under shared host load had wider spreads, including
10.6–78.9 ms for the tiny `check` controls. A single tiny run using
`/usr/bin/time -l` reported peak RSS of 6,340,608 bytes for previous `check`,
6,569,984 for current `check`, and 7,684,096 for `dump clif`.

The release executable grew from 5,169,592 to 10,169,416 bytes with static
Cranelift linkage. The staged install ran the dump with `PATH` unavailable and
contained the full third-party notices.

Final per-process CPU samples in microseconds, in measurement order:

```text
tiny previous check    5795.7 5917.4 5700.7 5806.6 5716.3 5885.7 5901.6 5817.0 6158.2
tiny current check     5854.5 5829.1 6300.9 5968.3 6242.5 5980.8 5952.4 6299.1 6199.6
tiny current CLIF      5935.2 6275.1 6358.3 5793.4 6424.6 6201.3 6539.7 6554.4 6374.0
512 previous check     7947.3 8395.0 7533.8 6964.5 7397.0 6976.2 6748.7 8283.5 8488.7
512 current check      8712.7 7886.5 7603.5 8218.8 8013.8 7887.2 8986.5 7538.3 7020.2
512 current CLIF       8059.5 8288.5 8199.0 8852.8 7605.3 8756.2 8617.7 7773.3 7744.5
```
