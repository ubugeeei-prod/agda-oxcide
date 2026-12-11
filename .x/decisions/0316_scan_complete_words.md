# Scan complete words from borrowed text

Validate the range before loading bytes. Load eight complete lanes with a
compiler primitive, and refine a candidate or partial word with the same
scalar loop as the reference byte search. The mask detects a candidate in
either byte order. OxCaml locality keeps the borrowed string from escaping,
and the compiler checks the heap-allocation contracts.
[OxCaml locality](https://oxcaml.org/documentation/stack-allocation/intro/) ·
[Allocation checker](https://oxcaml.org/documentation/miscellaneous-extensions/zero_alloc_check/)

The printable mask ORs the original and incremented high bits. A non-ASCII
lane already has a high bit and DEL gains one on increment. Bytes below DEL
can be incremented without a carry across lanes. Combine that mask with the
test for ASCII control bytes before looking for the two delimiters.

The colocated model proves exact scalar refinement after cleared blocks and
models carry into and out of the high bit for the printable test. Native cases
check the machine implementation across all single-byte values, lanes, ranges,
and every pair of adjacent bytes at selected word boundaries.
The focused coverage run reaches all 55 instrumented lines and all 40
decision outcomes in `scan.ml`, including the three invalid range checks.
[Measurements and controls](../bench/history/2026_12_11_scan_words/README.md)
