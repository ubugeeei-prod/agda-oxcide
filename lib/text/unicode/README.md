# Unicode character properties

`Unicode` supplies the character categories and simple case mappings needed
by the Agda character builtins. Each lookup is constant time and has a
checked strict zero-allocation contract. The same whitespace rule is used to
read Agda string gaps.

The tables share identical pages of 256 code points. A one-byte page index
selects the properties for a code point, or an entry in a dictionary of case
mapping deltas. Each delta is stored as a biased three-byte integer. The
tables fit in a native object of about 65 KiB on Apple arm64.

Regenerate from the [Unicode 15.1.0 release data](https://www.unicode.org/Public/15.1.0/ucd/UnicodeData.txt).
The input SHA-256 is `2fc713e6a31a87c4850a37fe2caffa4218180fadb5de86b43a143ddb4581fb86`.
From the repository root with the pinned opam tools on `PATH`:

```sh
ocaml .x/unicode/generate_unicode_tables.ml UnicodeData.txt \
  > lib/text/unicode/unicode_tables.ml
ocamlformat --inplace lib/text/unicode/unicode_tables.ml
dune runtest lib/text/unicode
```

The generator optionally accepts an oracle file as a second argument. The
oracle is nine bytes per code point from `U+0000` through `U+10FFFF`, inclusive.
Byte 0 holds GHC `Data.Char` flags `isLower`, `isAlpha`, `isPrint`, and `isSpace`
in bits 0 through 3. The following two little-endian 32-bit integers hold the
result of `toUpper` and `toLower` in that order. GHC 9.10.3 produced the
reference SHA-256 `22f843ac0ce587201a6bb2d3ae5362eb9dd21e419c499e2c95cb6ca3ed30597e`.
The test evaluates the packed tables over the full range in the same layout and
compares the MD5 `Digest` of the result with that of the reference,
`cd6d7d48e713fede15a34946c038e956`. The adjacent safe Agda
specifications cover range dispatch and the invariant for shared pages.

[Unicode data license](unicode_license.txt)
