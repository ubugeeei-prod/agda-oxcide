# JSON surrogate pairs

`Json.escaped_scalar` reads a `\uXXXX` high surrogate, requires a `\uXXXX`
low surrogate after it, and returns
`0x10000 + ((high - 0xd800) lsl 10) + low - 0xdc00`. The language server
reads client text through this path, so the result must be a
supplementary scalar, and different pairs must give different scalars.

[`json.agda`](../../lib/json/json.agda) takes the two offsets within
their 1024-unit ranges and proves, for every base `k`:

- `pair-bounded`: offsets below `k` give a pair below `k * k`; with
  `k = 1024` the scalar is at most U+10FFFF.
- `pair-supplementary`: adding the 0x10000 base never yields a unit
  decoded alone, which is below 0x10000.
- `pair-injective`: the pair value determines both offsets.

The statements are general in the base so that checking does not unfold
large literals. The model does not cover hex digit parsing or the error
paths for unpaired surrogates. The executable conformance test "should
combine every surrogate pair into its supplementary scalar" decodes every
high surrogate with boundary low surrogates and every low surrogate with
the extreme high surrogates and compares the UTF-8 result with the
formula.
