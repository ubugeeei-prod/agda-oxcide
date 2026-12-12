# Resume ASCII word validation after each Unicode run

[Decision 0172](0172_utf8_ascii_words.md) skipped an ASCII prefix in
`Utf8.valid`. The first non-ASCII byte sent the remaining input through
the scalar decoder, even if the suffix was entirely ASCII. Resume word
scanning whenever the next unconsumed byte is ASCII.

At a non-ASCII byte, inline the existing decoder and use its width. The
decoder reports width one on every malformed input. A non-ASCII scalar
takes at least two bytes, so a width greater than one establishes success
here without retaining the code point. The ordinary decoder still returns
its original scalar and width. This test is specific to the non-ASCII
branch.

For an ASCII run, check four complete words together. Their bitwise OR
has a high bit set in some lane exactly when one of the 32 bytes does.
Refine a candidate block using complete eight-byte loads and then
individual bytes in order. Guard each load with its remaining length.
Only a recognized ASCII run or one validated scalar advances the offset.
A rejected scalar ends validation. The tail calls preserve the existing
strict zero-allocation contract and keep the call stack bounded.

The [paired measurements](../bench/history/2026_12_12_utf8_rescan/README.md)
cover Agda source, protocol rendering and malformed input. Native tests
compare every byte in a 32-byte block before and after Unicode, validate
all scalar encodings, check malformed widths, and exercise a long input
alternating between ASCII and non-ASCII. The existing ASCII prefix lemma
applies to a suffix at any scalar boundary. Mapping the native word loads
to that model remains open.
