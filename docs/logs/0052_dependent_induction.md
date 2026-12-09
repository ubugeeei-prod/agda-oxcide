# Check and evaluate dependent induction

Add a dependent eliminator over checked datatype metadata. Its motive has an
explicit result universe. Constructor branches are checked against the entire
dependent constructor telescope. Every direct recursive field introduces a
typed induction hypothesis; clients cannot omit those hypotheses or bypass
constructor coverage. Empty elimination requires a scrutinee of the empty type.

Build branch types with semantic closures, preserving existing environments
instead of copying and shifting dependent type terms. Evaluate the motive and
branches once, sharing that branch storage with recursive hypotheses. Hypotheses
are single-owner delayed values: force and memoize only when conversion,
application, elimination, or explicit quotation needs them. Ignoring a recursive
field must not walk the subtree. A fuel-count test compares shallow and deep
already checked inputs to fix this property independently of wall-clock noise.

Neutral eliminations retain their motive, branches, and source scrutinee value.
Conversion compares those values and quotation reconstructs a term only when an
API requests one. Public terms use immutable branch lists; mutable arrays and
memoization cells stay private to the checker. Work and depth quotas cover
formation, branch checks, forcing, comparison, and quotation.

Native tests check recursive induction, result types that depend on a Boolean
scrutinee, dependent constructor fields, neutral family conversion, empty types,
coverage refusal, and unused hypotheses. Colocated safe Agda induction beta laws
provide a mathematical model, not implementation refinement. Source pattern
compilation and general termination analysis are subsequent layers.
