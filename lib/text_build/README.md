# Byte-string construction

`agx-text-build` exposes `Build`, a reusable bounded buffer for constructing byte
strings in source rendering, JSON output, and CLI input.
Appending borrowed string or byte slices copies directly into owned storage.
Capacity grows geometrically within the immutable byte limit; clearing retains
that storage. Invalid ranges and exhausted capacity leave existing bytes intact.

Publishing `contents` copies the used prefix into an immutable string. Published
strings never alias later buffer writes. Tests cover growth, reuse, source
offsets, arithmetic boundaries, refusal, and publication independence. The safe
model proves that appending parts publishes their concatenation however the
output was cut, that the growth policy always fits the request and never
exceeds the limit, that used ≤ capacity ≤ limit is preserved, and that an
append is refused only when the limit would be exceeded. It is a sequence
model, not a refinement of the native buffer.
