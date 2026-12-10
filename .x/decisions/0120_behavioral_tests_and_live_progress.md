# Behavioral tests and live progress

[Decision 0199](0199_direct_test_assertions.md) supersedes the original assertion syntax.

Use the owned test helper's `describe "group" [ it "should …" exercise ]` and
`expect actual |> to_equal expected` vocabulary across native tests. Retain
small named exercises for substantial cases, existing boundary matrices, narrow
exception expectations, and explicit allocation assertions. An unboxed
expectation wrapper avoids allocating per assertion; the compiler checks its
constructor's zero-allocation contract.

The developer runner observes bounded stdout and stderr while the child is
running. Completed groups appear immediately. Interactive terminals also show
the current behavior; compact mode keeps phase totals. Streams have separate
line buffers and separate complete retained logs. Machine-readable subprocess
output continues to parse stdout only.

An integration handshake makes the child wait for a marker written by the
parent's output callback. This detects implementations that only replay output
after process exit. Native tests cover split chunks, stream separation, output
limits, exit status, and timeouts. Colocated safe Agda models describe aggregation
and capture laws; they do not refine the native OS or terminal implementation.
