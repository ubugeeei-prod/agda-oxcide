# 0284 Check local instance prerequisites

A checked clause-local instance can take hidden parameters and erased
instance prerequisites. Register its datatype result after opening those
binders. For an erased goal, compare the result with rigid placeholders
first. Direct local evidence takes priority. A parameterized candidate
has to match without depending on a guess about its hidden parameters.

After application constraints settle, insert the hidden arguments and
verify the prerequisites in the lexical scope of the call. For a local
indexed prerequisite, probe competing witnesses without retaining any
assignments or delayed equations. Commit only an unambiguous result.
Prevent an instance from re-entering itself on the current search path
and charge recursive searches to the work and depth budgets.

Relevant parameterized local arguments still need general instance search.
Overlapping parameterized candidates are reported as unsupported until
candidate prerequisites can be checked independently.

[Corpus and timing results](../bench/history/2026_12_11_local_instance_prerequisites/README.md)
