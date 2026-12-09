# The lexer after a byte-class table and packed token storage

Code and conditions are recorded in the [environment](environment.json).
[Raw samples](samples.csv) retain every run: seven batches of 200 operations
for each stage and build, none discarded. `before` is the lexer of the recorded
commit; `after` is the lexer committed with this record.

Nanoseconds per operation on the generated fixture of 128 dependent
definitions (7,909 bytes), median with minimum and maximum of seven batches:

| Stage | before | after | before / after |
| --- | ---: | ---: | ---: |
| `agda_lex` | 724,181 (707,761–729,697) | 150,397 (146,309–152,683) | 4.8 |
| `agda_parse` | 223,289 (219,795–226,482) | 210,406 (209,148–213,726) | 1.1 |
| `agda_typing` | 564,805 (556,302–572,694) | 548,334 (542,052–555,053) | 1.0 |
| `agda_check` | 1,496,980 (1,473,180–1,505,175) | 928,972 (919,068–937,887) | 1.6 |
| `agda_edit` | 1,556,251 (1,525,298–1,577,316) | 975,188 (969,319–991,587) | 1.6 |

Lexing was half of a whole check and is now a sixth. Parsing reads tokens
through the same accessor and gained a little; typing does not read tokens and
is unchanged within the spread.

## A larger corpus

The fixture is small and regular. The same two lexers were also run in one
process over every `.agda` file of the pinned standard library fixture: 1,266
files, 5,397,718 bytes, 1,725,385 tokens. Three alternating passes each, wall
time for all files:

| | pass 1 | pass 2 | pass 3 |
| --- | ---: | ---: | ---: |
| before | 263.5 ms | 264.4 ms | 271.4 ms |
| after | 58.5 ms | 57.2 ms | 57.4 ms |

That is about 20 MB/s before and 94 MB/s after. With token storage disabled
the new scanner took 51 ms, so storing tokens now costs about a tenth of
lexing; before the change it cost more than the scanning did.

The two lexers produced identical tokens (kind, start, length, line, column)
and identical diagnostics for every file of that corpus and of the cubical
fixture together with this repository's own sources (1,161 files, 7.7 MB).

## What this does not show

One machine, one run of each configuration, other sessions active. The corpus
comparison used a tool that is not tracked and kept the previous lexer beside
the new one; it cannot be repeated from this commit alone. No hardware vector
instructions are used: after this change comments are a fifth of the bytes but
a small part of the time, which is dominated by work per token.
