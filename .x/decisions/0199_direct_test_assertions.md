# 0199: Use direct test assertions

Use `assert_eq ~expected actual` for structural equality and `same` for
physical identity. Keep `~show` for domain-specific failure output and the
specialized assertions for integers, strings, predicates, and exceptions.
The explicit label distinguishes the reference from the observed result.
Removing the expectation wrapper leaves one assertion call at each comparison.

Use the same direct assertions in library and integration suites. The owned
test runner still registers the cases in reading order and adds suite and case
context to failures. The test-helper suite checks both mismatch rendering and
allocation on matching integer comparisons.
