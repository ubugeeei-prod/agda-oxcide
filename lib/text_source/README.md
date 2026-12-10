# Source snapshots

`source.ml` implements immutable byte strings, checked half-open slices, allocation-
free slice comparison, and replacement. It deliberately preserves malformed UTF-8.
Every published string owns immutable storage. A replacement copies the source
once; persistent chunked storage is a future optimization requiring its own laws.

Slice equality borrows both snapshots. After the range checks, it compares
eight bytes at a time with native word loads, then checks the remaining bytes.
OxCaml checks the strict allocation contract at the interface.

`source.agda` proves, for a sequence model, that cuts lose no byte, that a
replacement changes only its range and can be undone, and that the
overflow-free range check accepts exactly the ranges with start + size within
the source. Equal prefixes and suffixes also imply equal snapshots. The
OxCaml tests exercise every word alignment and tail length. They enumerate
valid and invalid cuts, embedded NUL, malformed bytes, Unicode, CRLF, empty
input, and overflowing indices against the same take/insert/drop specification.
The model saturates cuts;
OxCaml rejects invalid cuts before copying. No machine-checked refinement of
OxCaml's alloc, integer representation, or `Bytes.blit_string` is claimed.
