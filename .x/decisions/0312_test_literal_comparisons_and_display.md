# Test literal comparison and diagnostic display

Cover literal equality and ordering with a matrix of natural numbers,
characters, whole strings, and shared UTF-8 suffixes. The comparison
oracle uses the literal kind, visible byte length, and visible bytes
for text. It compares signs and equality rather than relying on the
numeric magnitude returned by the comparator. Check the visible text
when the suffix starts at zero, inside the buffer, or at its end.

Exercise the same comparison through the evaluator with neighboring
literal keys, fallback branches, and the step budget at 63, 64, and
128 visible bytes. Upstream Agda 2.8.0 and `agx` checked a separate
eight-definition fixture with text patterns and a shared suffix.

Check free-variable ranges and structural equality across binders.
Compare exact diagnostics for nested binders, parenthesized projections,
name collisions, escaped literals, and abbreviations at the display
limit.

Targeted replays detect 19 previously passing variants in literal
dispatch, 48 in term operations, and 12 in display. The display replay's
one timeout occurred with both suites.

Both full runs used `./x mutate agda-oxcide/semantics/core`
with the default timeout and colocated tests.

| Revision | Mutants | Killed | Timed out | Survived |
| --- | ---: | ---: | ---: | ---: |
| `e42b194` | 1,392 | 968 | 15 | 409 |
| Literal and display cases | 1,392 | 1,029 | 15 | 348 |

The survivor list shrank by 40 variants in `term.ml`, 12 in
`print.ml`, and nine in `eval.ml`. `./x check` passed 1,104 native
tests and 109 specifications.
