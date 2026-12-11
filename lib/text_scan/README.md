# Byte scanning

The scalar and seven-lane SWAR searches share range and miss semantics. Both are
checked with OxCaml's non-allocation analysis. SWAR packs seven bytes into the
native 63-bit integer and uses a zero-lane mask to skip nonmatching groups. Exact
scalar refinement resolves candidate blocks and tails. It is endian independent
and reads only within validated ranges. It is not a hardware SIMD implementation.

`scan.agda` characterizes the scalar search: the result never leaves the text,
bytes without the needle are passed over, a miss reports the length, and the
first occurrence is reported exactly. It then proves that skipping whole blocks
cleared by any test that has no false negatives returns what the scalar search
returns, for every way of cutting the text into blocks. That is the argument
for seven lanes in a word and would be the same for sixteen in a vector
register. For the zero-lane mask it models each word as byte lanes with a
borrow passed between lanes and proves that the lowest lane equal to the
needle is always marked, so the mask has no false negatives
(`word-test-sound`, `word-find`). That 64-bit subtraction, `lnot`, and the
high-bit mask act lane by lane as modelled is not proved. Exhaustive
target-byte/lane/range
tests and randomized differential cases compare the SWAR implementation to the
scalar implementation, including high bytes and NUL.

There is deliberately no automatic architecture dispatch or speed claim yet.
Representative benchmarks must justify selecting SWAR over scalar. Future SIMD
backends must retain this same oracle and pass target-specific validation.
