# Open anonymous where modules over pattern variables

An explicit `module _ where` exports its public declarations without a
qualifier. A plain `where` still introduces clause-local declarations.
Carry the optional module name through clause compilation. Both forms
of module reuse the existing wrappers for refined pattern slots. Open
the anonymous contents through the same merge as an anonymous module,
temporarily for later clauses and permanently after checking the tree.

The parent can be private without hiding these exports. The nested
scope itself filters out private helpers. A named module still follows
its parent's visibility. The existing restrictions on where modules
below with clauses and on reordered telescopes remain.

All 26 cases of chapter 10 now agree with Agda. In additional probes both
checkers accept a typed private parent with an exported helper and a
reference from a later clause. Both reject a second definition of that
helper. The declaration tests also check the reverse reference and the
result of applying a helper to a refined clause's pattern variable.
