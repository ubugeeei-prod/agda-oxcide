# Share a seeded word hash

Expose native word mixing and borrowed byte-range hashing in `lib/hash`.
The mixer consumes seven bytes from each eight-byte load, preserving every
consumed bit before updating the state. It validates bounds before loading and
retains the eighth byte for the next word or the tail. The compiler checks the
strict allocation contract. The colocated model covers load bounds and the
order of updates.

The former interner also mixed bytes in order. Route the current interner
through `Hash.slice` and keep its independently checked range, spelling, and
collision limits. Exact byte comparison still determines symbol identity.
With a fixed seed, both versions admitted all 720 permutations of six bytes.

Four-byte hits stayed within 2% in the paired run. CPU time fell by 30% for
12-byte hits and by more than 75% for 64- and 1,024-byte hits. Each timed batch
kept the same checksum and allocated 80 bytes of fixed measurement overhead.
[Paired samples](../bench/history/2026_12_10_intern_word_hash/README.md)

Seeded, non-cryptographic hashing serves the same compiler-table role as
[rustc-hash](https://docs.rs/rustc-hash/latest/rustc_hash/). The implementation
uses its own native word format and mixing constants.
