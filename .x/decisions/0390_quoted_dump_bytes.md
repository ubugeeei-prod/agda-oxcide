# Quoted dump bytes read back

The lossless dump writes token and trivia bytes with
`Lossless_dump.quoted`: printable ASCII other than `"` and `\` is
literal, `"`, `\`, CR, LF, and tab have two-character escapes, and every
other byte is `\xHH` with lowercase hex digits. Snapshot readers and
reviewers rely on two things: the bytes can be recovered exactly, and a
quoted string ends at its own closing quote.

[`lossless_dump.agda`](../../agda-oxcide/syntax/dump/lossless_dump.agda)
now models those spellings and a reader that stops at the first
unescaped `"`, and proves:

- `hex-reads-back`: the `\xHH` spelling of every byte below 256 reads
  back as that byte. It is checked for all 256 bytes by evaluation.
- `escape-step` and `literal-step`: each byte's spelling is read in one
  step.
- `quote-reads-back`: the quoted bytes followed by `"` read back as the
  bytes, with the reader stopping exactly after that quote, whatever
  follows.

This is a specification proof about the spelling model. It does not
model the run batching of `append_slice`, the output budget, or the
surrounding row layout. No new executable test was added because
`quoted` is internal; the snapshot tests of the dump remain the
executable evidence for the concrete output.
