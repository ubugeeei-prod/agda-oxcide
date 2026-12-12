# Scan JSON scalar tokens before updating the parser cursor

[The previous parser measurements](../bench/history/2026_12_12_text_optimization/README.md)
showed higher elapsed time on a wide numeric array in both trials and a
regression on a formatted object in one trial. Keep the single-pass list
construction and reduce work inside the element loop.

## Token boundaries

The value dispatcher already knows the first byte. Reuse it when parsing a
number or a literal. Scan a digit run with an index local to that run and
update the reader once at its end. The start is either the byte after a
known nonzero digit or the current offset after a decimal point, exponent
or exponent sign. Check the upper bound before each unchecked byte load.
Zero consumes exactly one integer digit. Missing fraction or exponent
digits still fail at the first missing digit. Literal mismatches publish
the exact mismatch offset and raise the original diagnostic.

The only accepted numbers of length one are the ten ASCII digits. Share
those ten immutable values through a fixed `Iarray`. Construct it once at
module initialization, independent of all inputs. Keep the original slice
for every other spelling, including negative zero, fractions and exponents.
There is no input-dependent interning table.

## Array siblings

Process up to two siblings per tail call to link longer lists with fewer
recursive calls. Require a separator after each element before attempting
the next. Both use the same child depth and independently consume a node.
The tests cover one through eight siblings with exact and insufficient
budgets, missing separators and trailing commas. Existing wide arrays and
deep nesting still exercise the default limits.

[Paired parser measurements](../bench/history/2026_12_12_json_numbers/README.md)
include mixed numbers and language server messages, plus an isolated trial
of processing siblings in pairs. The change in full language server latency
remains unmeasured.
