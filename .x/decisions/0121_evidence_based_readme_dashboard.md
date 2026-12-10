# Evidence-based README dashboard

Render an owned, accessible SVG from retained verification metadata, a dated
pinned standard library report, and every batch of the scoped solver comparison.
Use the bundled JSON implementation and standard library. No charting runtime,
external service, or image-generation dependency is required.

`./x check` records module/test/specification colocation, named-case counts,
revision, dirty state, UTC time, and implementation/test/specification hashes
only after the complete check succeeds. `./x dashboard` refuses stale hashes,
renders fully in memory, and atomically replaces the figure. CI retains its own
verified figure per architecture without writing generated commits.

Colocation is not line or branch coverage. Independent model proofs are not
native implementation refinement. Module acceptance is not language completion.
The full-context solver improvement is not a whole-compiler or upstream Agda
speedup. These boundaries remain visible in the figure and its documentation.
Historical compatibility and timing observations retain their original dates,
revisions, limits, hashes, and rejected/slower results.
