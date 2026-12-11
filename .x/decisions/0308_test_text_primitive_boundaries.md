# Test the observable boundaries of text primitives

Select the character and string primitives from the `core` mutation run
at `3ceed1d`. The colocated evaluator tests now exercise ASCII and Latin-1
classification, scalar conversion at the surrogate and wrap boundaries,
UTF-8 rendering, ambiguous escape separation, ordered conversion between
strings and character lists, and append and equality on shared suffixes.
The quotation budget case checks that the exact budget succeeds and that
one fewer step raises `Resource_exhausted Steps`.

With the same instrumented evaluator, 119 of the 197 selected variants
passed the previous evaluator tests and failed the expanded tests. One
previously passing variant timed out. Normal evaluation passed all 26
named cases. A separate 15-proof fixture covering scalar conversion,
classification, and quoting was accepted by upstream Agda 2.8.0 and `agx`.
The character conversion expectations follow the
[Agda built-in character documentation](https://agda.readthedocs.io/en/latest/language/built-ins.html#characters).

`./x check` passed 1,070 native tests and 109 specifications.

Both full runs used `./x mutate agda-oxcide/semantics/core` with the
default timeout and the colocated tests.

| Revision | Mutants | Killed | Timed out | Survived |
| --- | ---: | ---: | ---: | ---: |
| `3ceed1d` | 1,392 | 669 | 10 | 713 |
| Text boundary cases | 1,392 | 793 | 13 | 586 |

The survivor list shrank by 120 sites in `eval.ml` and seven in `term.ml`.
The timed-out string variant in the targeted replay moves the decoder
cursor backward after reading a scalar.
