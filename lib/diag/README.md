# Diagnostics

One source-owned diagnostic contains severity, a stable category, a primary
byte range, related labels, notes, and proposed edits. Rendering never reads a
file. A diagnostic keeps the immutable snapshot that produced its coordinates,
including when that snapshot belongs to an imported module.

`Rich` shows exact spans inline, followed by related locations, notes, and fixes.
Without ANSI, `⟦` and `⟧` delimit the selected bytes. With ANSI, the selected
spelling is underlined. This avoids guessing the display width of Unicode or
tabs. Excerpts inspect at most 192 bytes before and 384 bytes after the origin;
an empty span is visible, and a continuing span is identified explicitly.
Control bytes, malformed source bytes, and bidi overrides are escaped.

`Compact` emits one line containing location, category, and message. It leaves
the rich details in the model rather than generating and compressing a rich
report. This is the low-token view for agents and logs.

`Json` emits schema-1 data with original byte ranges and complete edit contents.
Invalid UTF-8 metadata is represented explicitly as an object with
`encoding: "bytes"` and a hexadecimal `hex` value. ANSI never enters compact or
JSON output. Rendering refuses an exhausted output budget before publishing a
partial report; callers may retry with a bounded message.

The safe model states that presentation retains the original diagnosis and
origin. Native cases cover source excerpts, controls, limits, byte encoding,
notes, edits, and presentation modes. These are not a refinement proof of the
renderer or a claim about terminal grapheme layout.
