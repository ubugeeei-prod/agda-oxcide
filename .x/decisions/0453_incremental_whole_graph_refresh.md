# Refreshing a whole incremental graph gives from-scratch values

Records [0438](0438_incremental_histories.md) and the earlier sections of
[`incremental.agda`](../../lib/incremental/incremental.agda) cover the
edges of one dependent: a publish keeps an edge faithful, a history of
publishes does too, and a dependent whose stamps are unchanged may reuse
its result. They left open the recursive refresh of a whole graph.

Module `Refresh` models a graph of inputs and derived queries, numbered
in dependency order, so a node's dependencies index the nodes before it.
A refresh at revision r runs in that order. Each input publishes its new
value. Each derived query compares its dependencies' new stamps with the
stamps of their previous cells. It keeps its cell when none moved, and
otherwise publishes its function of the new dependency values. The
engine's memo of seen stamps is modelled as the dependencies' cells at
the previous refresh. `refresh-correct` proves that if every derived cell
held its function of its dependencies' cells (`Consistent`) and every
stamp was below r (`Below`), then after the refresh:

- every cell holds the value that from-scratch evaluation gives
  (`refresh-exact`);
- the state is `Consistent` again and every stamp is below r + 1, so the
  same argument applies at every later revision;
- every cell reached its new state through publishes after it was read
  (`Moved`), which is how the per-edge `history-faithful` enters the
  proof.

The model refreshes every query at every revision. It does not cover
demand-driven refresh, queries left unverified across revisions, dynamic
dependency sets, cycles, failures, or the budgets. Earlier sections cover
the last two separately. This is a specification proof about the model,
not a refinement proof of `incremental.ml`. The executable test "should
ensure that incremental results agree with 1,001 fresh evaluations"
compares the engine with from-scratch evaluation on randomized graphs.
