# Perfect hash placement

`Static_map.layout` gives each bucket a code: vacant, a singleton slot,
or a displacement from which each key's slot is computed. A group of
keys sharing a bucket takes a displacement only when `fits` finds every
proposed slot empty and not proposed earlier in the same attempt; then
`commit` writes the group. A singleton takes the next empty slot. The
lookup in `find_slice` follows the bucket code to one slot and compares
the stored key exactly.

[`static_map.agda`](../../lib/static_map/static_map.agda) now models the
tables as functions and the bucket and slot functions as given, and
proves:

- `placed-found` and `found-stored`: a placed key is found, and a found
  key is the key stored in its slot, so nonmembers are never found.
- `not-proposed` and `commit-holds`: committing a fitting group leaves
  marked or occupied slots unchanged and holds each group key at its own
  proposed slot.
- `place-group` and `place-single`: placing a fitting group, or a
  singleton in an empty slot, in a vacant bucket keeps every key placed
  earlier findable and places the new keys.

This is a specification proof about the placement steps. The model
does not include the hash functions, the sort of buckets by size, the
probe, displacement, and seed limits, or the serial-numbered marks,
which it reads as a fresh set for each displacement tried. The native
tests remain the evidence that the bounded search succeeds and that
built tables find every member.
