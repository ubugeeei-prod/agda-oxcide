# Rotate serial import candidates

A sequential check uses the second demand for an import to capture its
checked prefix. Eight distinct first demands previously occupied every
registry slot for the remainder of a batch. Later roots would keep
checking a shared dependency from source.
[Sequential prefix reuse](0333_reuse_serial_imports.md)

At capacity, admit a new candidate by removing the oldest entry seen
once. Keep finalized entries, including capture refusals, in their order.
Finding a candidate walks the eight-entry list once and uses OxCaml's
`or_null` to return the remaining list without boxing the outcome.
Successful removal rebuilds only the prefix before the retired entry.
[OxCaml nullable layout](https://oxcaml.org/documentation/unboxed-types/or-null/)

Each serial cache holds up to eight keys and one large prefix. A hit
validates dependency bytes and resolved paths and charges the saved
steps. A failed restored check replays the source loads under their
original byte allowance.

The Agda model returns either a proof that the list is finalized or a
certificate for removal of its oldest single demand. Removal preserves
the ordered finalized keys and leaves space for exactly one new key.
The executable test covers admission after saturation, retention of a
checked prefix, the order of eviction, and a fully finalized registry.
[Colocated specification](../../agda-oxcide/semantics/check/check.agda)

[Paired CLI measurements](../bench/history/2026_12_11_serial_import_admission/README.md)
