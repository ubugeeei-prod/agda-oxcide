# 0266 Scope result families to a projected argument

After ordinary constraints settle, a postponed result-family equation may
have both a record and one of its projections in the argument spine. For a
function-type result, try an inverse that binds references through that
projection to the corresponding argument, omitting the whole record from the
inverse. Check the entire result with the existing scoped renamer before
installing the solution. An occurrence that needs the record itself leaves the
equation postponed.

The kernel cases exercise both the scoped solution and refusal when the whole
record is required. In `Data.Fin.Properties` the sum eliminator now checks and
the first diagnostic moves to a named clause module.

[Corpus and timing results](../bench/history/2026_12_11_projected_result_families/README.md)
