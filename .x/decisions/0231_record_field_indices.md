# 0231 Refine one field of an eta record in a constructor equation

Two projections of the same field from distinct flexible record slots
can refine the later slot. Require the same record type and eta equality.
Give that field the earlier slot's projection and retain the old values
of the other fields. Keep the runtime slot available for the projections
that still refer to it.

The substitution updates dependent field types. Matching `refl` on two
field equations can establish equality of dependent pairs. Matching only
the first equation still leaves the second field undetermined. The
colocated Agda proof and both executable cases exercise this distinction.

Update a previously expanded record by replacing one list element and
sharing the remaining fields. Read every original projection at most once
when first expanding a neutral slot.

[Corpus and timing results](../bench/history/2026_12_11_record_field_indices/README.md)
