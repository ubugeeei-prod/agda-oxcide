# Size constraint solver

Solve the size constraints of Agda's sized types under the hypotheses of a
typing context, as Agda 2.8.0's `WarshallSolver` does. Sizes are rigid
variables, flexible variables (metavariables), constants, and ∞, each plus an
offset. The library knows nothing about terms: the caller numbers the
variables and turns the solution back into terms.

Constraints and hypotheses become edges of a graph labelled with a
comparison and an offset, which is closed transitively. A flexible variable
with lower bounds is solved to their least upper bound relative to the
hypotheses, otherwise to the greatest lower bound of its upper bounds; one
with neither stays unsolved, and the caller may set it to ∞. Solving
repeats until no flexible variable is solved, which finds constraints that
become unsolvable only once others are solved (Agda issue 2096).

The graph work is bounded. Reaching the bound raises `Resource_exhausted`,
distinct from an unsolvable problem.

The safe model proves the algebra of edge comparisons, the equality of
normalized weights for two forms of a finite bound, and agreement between
forward and reversed collection of simplified comparisons. The collection
proof covers both output order and rejection. The graph and the solver's
solution strategy remain outside the model.
