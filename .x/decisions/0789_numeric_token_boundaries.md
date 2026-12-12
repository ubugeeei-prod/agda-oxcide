# Exercise numeric token boundaries before floating-point parsing

Keep the [lexer tests](../../agda-oxide/syntax/lex/lex_test.ml) independent
of the parser's [floating-point assembly](0775_float_literals.md).
In `(-9.0E-9)`, check the negative integer, dot, exponent and enclosing
parentheses separately. The magnitude reader should return 9 for `-9`
and refuse `0E-9`. A test of the final numeric value alone cannot
establish those token boundaries.

## Agda controls

Agda 2.8.0 with `--no-libraries --double-check` and the development
`agx check` agreed on small modules with these declarations.

| Use | Examples | Outcome |
| --- | --- | --- |
| Terms of type `Float` | `-09e+0`, `9E09`, `-9.0E-9`, `0e-0` | Accepted |
| Terms of type `Nat` | `0xE9`, `0x1e2` | Accepted |
| Names bound to naturals | `1E+`, `9E-`, `+5e3`, `0x1e-2`, `0x:`, `0xG`, `1x2`, `0a1` | Accepted |
| Mixfix names containing literals | `f_09e+0`, `1e+2_3`, `1_2_e3`, `1_0_`, `1_A` | Rejected |

## Mutation results

Run `DUNE_JOBS=2 ./x mutate --timeout 2 agda-oxide/syntax/lex/lex.ml`
at `dd052f76` and again with the extended tests. Both runs built every
mutant of the whole lexer and ran its colocated tests.

| Tests | Mutants | Killed | Timed out | Survived |
| --- | ---: | ---: | ---: | ---: |
| Original | 817 | 654 | 23 | 140 |
| Extended | 817 | 666 | 23 | 128 |

The original tests missed a change to the stored code for `Negative`
that made it decode as `Exponent`. Other removed survivors changed
handling of the leading sign, radix, digit separators or the last
digit in the magnitude overflow check. Include the decimal spelling
of `max_int + 1` so the preceding digits are still in range.

Some mutations have no visible effect on token classification. For
example, extending the hexadecimal letter range through G produces
digit 16, which the separate radix check still refuses. The remaining
survivors have not all been classified. Timeouts stay separate from
kills. All 31 lexer and 92 parser cases passed in the native suites.
