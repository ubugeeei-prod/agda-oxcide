# 0118: solve full-context substitutions without a position table

Fresh metavariables usually receive every variable of their context in order.
The inverse substitution is then the identity. Recognize exactly that raw spine
in a linear, allocation-free pass and rename variables by their level instead
of building a list and searching it for each occurrence. Extend this identity
directly under binders. Other substitutions retain the general algorithm.

The optimized path retains scope checking, the occurs check, frozen-variable
handling, and the ordinary installation of a checked solution. Frozen target
metavariables are refused before inversion. No solved values are cached across
changes in semantic state.

The safe colocated specification proves that the recognizer accepts exactly a
complete context. Native differential tests compare both renaming algorithms
under binders and projections and check escaping and cyclic solutions. These
are scoped model proofs and executable correspondence evidence, not a completed
refinement proof for the implementation.

The dedicated 512-variable case is about 33 times faster with about 57% less
allocation in the retained local samples. Source-level and unrelated stages are
also retained; this is not a full-check or upstream Agda speedup claim. See
the measured report beside the raw data.
