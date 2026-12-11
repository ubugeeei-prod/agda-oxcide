# Parallel scaling of a 62-root standard-library batch

`agx check` with several roots checks them on worker domains through
`Parallel.map`. Each root is checked in its own session, and workers share
only the image of a common first import
([decision 0216](../../../decisions/0216_parallel_checked_imports.md)). A
serial batch, `--jobs 1`, shares checked imports structurally across roots
([decision 0337](../../../decisions/0337_share_serial_import_state.md)).

The batch is every fifteenth module, in path order, of the 916
standard-library modules that check with exit 0 on their own: [62 roots](roots.txt).
A batch stops at the first failing root under `--jobs 1`, so a list with
failures measures different work at different job counts. The release build at
`c4fc1f2` ran on a dedicated Blacksmith testbox with 32 vCPUs. Wall and user
time come from GNU `time`. Every run gave the same output and exit status.

| Jobs | Wall s | User s | Peak RSS MiB |
| ---: | ---: | ---: | ---: |
| 1 | 8.97 | 8.64 | 793 |
| 2 | 6.10 | 9.80 | 1,410 |
| 4 | 4.54 | 11.43 | 1,964 |
| 8 | 4.12 | 16.16 | 3,248 |
| 16 | 3.59 | 22.64 | 3,802 |
| 32 | 3.49 | 34.88 | 4,289 |

The speedup stops near 2.6×. Two things limit it.

- **Duplicated import checks.** Checked one process per root, the 62 roots
  take 14.45 s of user time ([per root](single_roots.csv)). The serial batch
  takes 8.64 s because it reuses imports, but a parallel worker rechecks
  every import closure after the first import.
- **CPU per root grows with the number of domains.** At 32 jobs the batch
  spends 34.9 s of user time, 2.4 times the independent processes. OCaml 5
  collects every domain's minor heap in a stop-the-world section, so each
  domain also pays for the minor collections of the others. The longest
  root takes 1.82 s alone (`Data/List/Relation/Binary/Disjoint/DecSetoid`),
  and under that contention it sets the 3.5 s wall time.

Two trials changed neither limit.

- A per-worker serial import cache, `Parallel.map_with` with
  `Check.serial_import_cache` in place of the shared first-import registry,
  measured within 2% of the current code at every job count (3 runs each).
  Roots that land on the same worker rarely share a prefix that fits the
  serial cache's limits.
- Minor heaps of 64 Ki to 16 Mi words, and `o=120` (2 runs each), stayed
  within 10% of the default wall time at 8 to 32 jobs. Smaller heaps
  increase user time at 32 jobs, from 34 s to 68 s at 64 Ki words, and larger
  ones slow `--jobs 1`.

Removing these limits needs shared checked modules across workers, or
fewer stop-the-world collections per root. Neither is a local change, and
this record leaves both open.

[Samples](scaling.csv)
