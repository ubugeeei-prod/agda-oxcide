# Follow nested copatterns and type the intersection of faces

At a record path endpoint, descend through a child record only if the
compiled auxiliary for that field has its own copatterns. Recover the
field functions from the eta record plan or the lazy copattern leaf.
Compare dependent fields in telescope order. Compare function fields at
their domain and codomain, so a primitive awaiting an argument can agree
with a named function. Keep ordinary conversion for a whole record
returned as one field. This distinction matters for no-eta records.

On overlapping system clauses, retry failed conversion at the common
restricted type. A projected function in a dependent pair can also need
eta there. For a final local system with signature holes, let its use
constrain the signature before substituting endpoints into the holes.
All clauses and their overlaps still have to pass.

Agda 2.8.0 and agx accept the nested projection from a reconstructed
no-eta record to the original. They reject a constant Boolean field and
a whole record variable at the reconstruction endpoint. They also
accept the overlap of constant Nat transport with identity and reject
successor on that face. The pinned Univalence module reaches Lift at
line 278, past EquivContr and uaη. The level maximum there needs more
inference.
