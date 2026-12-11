# Render deletion fixes as removals

A lint fix for trailing whitespace has an empty replacement. Show `remove`
with the location in a rich diagnostic. A replacement containing a space
still renders as a replacement. The JSON diagnostic carries the exact
replacement bytes and range.

The CLI snapshots capture the lint output, including the visible goal that
survives the formatting fix, and the rich and compact presentations of a
type error. An independent formatter case checks that the rendered source
passes type checking and format verification. The colocated Agda model
classifies empty and nonempty replacement bytes.
