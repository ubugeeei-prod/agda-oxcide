# Text construction

Reuse one bounded byte buffer for source rendering, JSON output, and CLI input.
Appending borrowed string or byte slices copies directly into owned storage.
Capacity grows geometrically within the immutable byte limit; clearing retains
that storage. Invalid ranges and exhausted capacity leave existing bytes intact.

Publishing `contents` copies the used prefix into an immutable string. Published
strings never alias later buffer writes. Tests cover growth, reuse, source
offsets, arithmetic boundaries, refusal, and publication independence. The safe
Agda append laws describe a sequence model rather than native buffer refinement.
