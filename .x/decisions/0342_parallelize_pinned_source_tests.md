# Parallelize pinned source tests

Schedule eight conformance shards in Dune's `concurrent` test action.
Partition the file and stdin cases by their position in one logical sequence.
Each case keeps its existing invocation, output checks, and timeout. The
checker executable argument alone still runs the full sequence, which is
useful for a serial replay.

The shard check compared the ordered case lists with the serial run. All 103
cases ran exactly once with two, four, and eight processes. Separate processes
let Dune schedule them with its job budget. [Concurrent actions][concurrent]
and [job limits][jobs] describe the scheduling controls.

## Measurements

Hyperfine measured three warm, forced runs of each Dune alias on the same
Apple arm64 host and production tree at `18a82bf`. Times are means in seconds.

| Dune alias | One process | Four shards | Eight shards |
| --- | ---: | ---: | ---: |
| `@.x/fixtures/runtest` | 6.941 | 2.452 | 2.249 |
| `@runtest` | 8.861 | 6.432 | 6.006 |

Eight shards had the lowest wall time in both measurements. A trace of the
eight-shard run showed the nested Dune builds in `cover_run_test.exe` on the
remaining critical path. In that run the coverage command suite took 6.37
seconds.

At `4b6e8c8` with this change, `./x check` passed all 1,359 tests. A
serial replay in the same instrumented workspace produced an identical set of
coverage points to the eight-shard run. Both reached 8,950 of 9,950 branch
outcomes (89.95%), with zero skipped counter points.

A separate dependency probe found a tradeoff for caching the fixture action.
Putting the entire pinned corpus in Dune's source tree raised the probe's warm
latency from 41 ms to 499 ms. More precise fixture dependencies would limit
that cost for targeted test runs.

[concurrent]: https://dune.readthedocs.io/en/stable/reference/actions/concurrent.html
[jobs]: https://dune.readthedocs.io/en/stable/reference/config/jobs.html
