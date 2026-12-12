# Include instance constructors in the document outline

An Agda record can mark its constructor as an instance. Its parsed
declaration is wrapped in an instance block, so the outline now visits
those members with the same rules as the record body. Datatype constructor
groups use the same traversal at each nesting level.

The executable case checks source order and symbol kinds for a record
instance constructor, a datatype instance group, and a nested group.
Pinned Agda 2.8.0 accepts those declarations and warns about the redundant
outer instance in the nested group. The safe outline model proves that
nesting groups preserves their members’ positions relative to the
following declarations in the list.
