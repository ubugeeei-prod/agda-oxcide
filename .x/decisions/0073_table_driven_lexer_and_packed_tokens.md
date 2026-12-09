# 0073: A table-driven lexer with packed token storage

## Decision

The lexer classifies an ASCII byte by one lookup in a 256-entry table and
decodes UTF-8 only from a byte of 0x80 or more. Names, blanks, and the insides
of comments are consumed in runs. Keywords are compared against the source
bytes directly.

Tokens are stored in two byte buffers, one byte for the kind and four 32-bit
words for start, length, line, and column, instead of five OCaml arrays.
Sources of 2 GiB or more are refused as a resource limit.

No hardware vector instructions are used yet.

## Rationale

Measured first: lexing was 0.72 ms of a 1.50 ms check of the generated
fixture, 91 ns per byte. Disabling token storage in a copy of the lexer showed
that storing tokens cost more than scanning them. Five `int array`s grow by
copying five times and are scanned word by word by the collector although
they hold no pointers; byte buffers are neither scanned nor copied
elementwise.

The remaining scanning cost was per scalar and per word: every scalar was
decoded twice through the general decoder, and every word was compared with
up to twenty literals through a bounds-checked slice comparison. A class table
removes the decoder from ASCII text, which is nearly all of a source.

The toolchain's compiler does recognize NEON builtins on arm64 (compare,
narrowing shift, and unaligned 128-bit loads from strings were verified in the
generated assembly), but each `external` needs a linkable symbol, the builtins
are specific to one architecture while CI builds on another, and after this
change the time on the standard library is spent per token, not per byte:
comments are a fifth of its bytes but are already skipped in runs. A vector
kernel is not justified by these measurements. It becomes worthwhile when a
consumer scans long runs, such as building a line index or validating UTF-8.

Pre-sizing the buffers from the source length was tried and removed: it broke
the existing guarantee that one long token allocates a constant amount.

## Evidence

`.x/bench/history/2026_12_10_lexer/`: `agda_lex` 724 µs to 150 µs (4.8 times),
`agda_check` 1,497 µs to 929 µs (1.6 times); the standard library fixture, 5.4
MB, in 57 ms instead of 264 ms. The previous and the new lexer produced
identical tokens and diagnostics on 2,427 files (13.1 MB) from the two fixture
libraries and this repository.

Three new named cases: positions after comments with tabs, line ends, longer
scalars, and lone delimiter bytes; names and blanks that mix ASCII with longer
scalars; and token storage read back after growing many times. The existing
cases, including random bytes reconstructed exactly and constant allocation
for one long token, pass unchanged. `Lex.token` remains checked `zero_alloc`.

## Open questions

- Work per token now dominates: about 29 ns per token on the corpus. The
  token record is written through memory on every step.
- Each `agx check` process still takes about 5 ms for the smallest file. That
  floor is not lexing and has not been profiled.
- A line comment is whatever begins with `--` at the start of a token.
  Checked later against upstream Agda 2.8.0, which reads `-->` and `--x` as
  comments and `x--y` as one name, as agx does; a named case now states it.
- The differential tool is not tracked. A retained reference lexer would let
  the comparison be repeated.
