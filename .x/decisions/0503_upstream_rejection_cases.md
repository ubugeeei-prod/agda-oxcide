# Run a selection of upstream rejection cases

The compatibility corpus measures acceptance of package modules. The owned
negative suite checks authored examples. Add a separate set of references to
Agda's `test/Fail` sources to exercise the rules on unchanged upstream
regression cases. The sources and licenses stay in the pinned Agda checkout
at `3d04bacca842729f9c0869b9287256321b5f450f`.

Each inventory row pairs the Agda error code with an agx diagnostic fragment.
The oracle requires Agda 2.8.0 to exit 42 with the expected first error code.
The Dune test requires agx to exit 1 with the specified first diagnostic in
the selected source. This allows the checkers to phrase the same rejection
differently while catching an acceptance, a failure for a different rule, or
an infrastructure failure. Each Dune action depends on its selected source
and the checker. The oracle checks private copies so that Agda interface
files stay out of the pinned checkout.

All 29 initial cases pass on both checkers. They exercise coverage, index
unification, positivity, termination, guardedness, conversion, universe
bounds, instances, relevance, safe mode, and builtin signatures. Passing an
accepted module to the negative runner failed. Changing either checker's
expected reason in a scratch run also failed as intended.

The initial selection uses builtin imports and options declared in the
source. Cases with local supporting modules or additional command-line
options need their inputs declared before they can join the suite.
