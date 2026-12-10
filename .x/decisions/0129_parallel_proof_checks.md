# Run independent proof checks concurrently

The upstream Agda proof phase launched 87 processes in series. Queue the
proof targets by directory and start up to eight directory jobs by default.
Run one proof at a time within a directory, where Agda may write the
interfaces of local imports. Retain `--ignore-interfaces`, `--safe`, and
`--without-K` for every invocation. Preserve the failing child's log, stop
active siblings on failure, and reap them before returning.

Read the pinned fixture manifest with the owned JSON parser in one pass.
Run formatting, builds, and behavior checks in the native Dune graph.
Reuse its built agx for the self-check. A full check reports summaries by
phase, keeps bounded activity in rich output, and retains subprocess logs.

On a prepared Apple M5 Pro checkout, the previous full check took 36.32
seconds. Two warm runs with the new default took 16.64 and 16.26 seconds.
For the same new build and 682 named cases, forcing one proof worker took
33.78 seconds. The proof phase took 27.04 seconds with one worker and 9.38
and 9.56 seconds with eight. These runs used the pinned local toolchain.
They do not measure a cold build or toolchain installation.
