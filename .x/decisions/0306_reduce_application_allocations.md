# Reduce temporary allocation in application evaluation

A two-second sample of the 46-root standard-library check repeatedly showed
the evaluator's application collection path and garbage collection. Keep
the first evaluated argument separate until the head is known. A neutral
global builds its retained elimination spine directly. Functions and
primitives receive the existing argument list, and application order stays
the same.

Return the optional result of builtin natural arithmetic as
[`value or_null`](https://oxcaml.org/documentation/unboxed-types/or-null/).
The successful result already owns its value, so it can cross the fast-path
boundary without an option wrapper. The evaluator still falls back to the
case tree when the builtin cannot reduce.

The native probe measured 24 fewer heap bytes per two-argument neutral
application and 16 fewer bytes per builtin addition. In the release CLI,
three standard-library modules retired 0.7% fewer instructions. The paired
wall-time intervals included zero. All measured check outputs and
step-budget diagnostics agreed.
[Measurements and reproduction](../bench/history/2026_12_11_application_allocations/README.md)
