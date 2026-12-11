# The lossless tree section reads back as the source

AGENTS.md requires syntax storage to keep every source byte, including
trivia and malformed input. Three proofs covered pieces of this separately:
`lex.agda` proves that token lengths summing to the source length cut it
without loss, `tree.agda` proves that a green node's leaves spell its text
and that a child's offset is its parent's plus the earlier widths, and
record 0390 proves that one quoted byte string reads back. This record
joins them at the output a reviewer reads, and adds a conformance test over
the pinned corpora.

## What is proved

[`lossless_dump.agda`](../../agda-oxcide/syntax/dump/lossless_dump.agda)
models the leaf rows of the dump's tree section. `Lex.tree` puts one leaf
per token under the root, and `Lossless_dump` prints one row per leaf: a
label (tree kind, lexer kind, half-open range), the bytes of that range
quoted, and a newline. In the model the label is any function of the
token's index, start, and length, where the start is the running sum of the
earlier lengths, as a red view computes it.

- `section-reads-back`: for every byte source, every cut whose lengths sum
  to its length, and every labelling that writes no `"`, a reader that skips
  each label to its first `"`, reads the quoted bytes, and expects a newline
  returns exactly the source.
- `row-reads-back`: one row reads back as its token's bytes before the
  rows after it.
- `quote-length` and `read-quoted`: quoting only lengthens, so the remaining
  input is fuel enough for the quoted reader of record 0390.

The lexer's lengths satisfy the sum hypothesis by `Scan.sum-lex` in
`lex.agda`; the kind names, ranges, and indentation in the native labels
contain no `"`.

## What is tested

[`lossless_corpus_test.ml`](../fixtures/lossless_corpus_test.ml) runs on
every `.agda` file under `.x/fixtures/owned` and the pinned upstream
checkouts under `.x/fixtures/git` (about 9,300 files and 20 MB), bounded
to 16,384 files, 1 MiB per file, and 64 MiB in all. For each file it
requires that:

- the tokens partition the bytes into nonempty consecutive ranges;
- `Tree.to_string` and `Tree.iter_tokens` of the token tree give the source;
- each red leaf's offset and end are its token's start and end;
- the quoted leaves of `Lossless_dump.render_tokens` read back as the
  source.

The tree checks also run on two malformed variants of each file: a prefix
cut at a pseudo-random byte, which can split a scalar, a comment, a string,
or a CRLF, and the file with a damaging fragment inserted (`\xff`, a lone
UTF-8 lead byte, a truncated three-byte sequence, NUL, CR, `{-`, `"`, or
`{!`). The dump check also runs on 2,000 random byte strings. All passed at
the commit that added the test; no divergence was found.

## Scope

The proof is a specification proof about a model of the leaf rows. It does
not model the root row, the concrete section, the output budget, or hash
consing, and it does not show that `render_tokens` prints these rows. The
test is executable conformance evidence for the native lexer, tree, and
dump on the corpus and the generated inputs; it is not a refinement proof.
The test's reader takes each payload up to the row's last `"`, while the
model's reader stops at the first unescaped `"`; on a well-formed row both
end at the same quote.
