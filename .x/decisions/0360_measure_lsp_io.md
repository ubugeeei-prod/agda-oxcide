# Measure language-server I/O

The native benchmark client sends one request at a time to a release server
over two bounded-wait pipes. It reuses the shared framing code and the native
benchmark clock. An exchange enters the CSV only after the response is
validated. A failed or incomplete session publishes no samples.

Byte-identical 4 KiB and 256 KiB updates exercise stdin without invalidating
the previous check. A 512-symbol outline exercises stdout. The import cases
use identical source bytes and edit patterns, with a chain of eight modules
backed by disk files or editor snapshots. Both cases check the result and
report frame sizes. Fixture counts describe the expected source reads.

The existing benchmark collector retains the per-exchange CSV and reports the
median and p95 alongside the other release measurements.
