# Use path types to guide comparison and local inference

The pinned GroupoidLaws module exercises several consequences of the
path semantics in decisions 0569 and 0676.

- Two named definitions waiting for interval patterns can have different
  heads. Compare their PathP arguments and then evaluate both at the same
  fresh point. The interval variable distinguishes the inverse of an
  arbitrary loop from reflexivity. In a partial element, eta supplies the
  same erased proof as an explicit application.
- Abstract a neutral line, including a constant, under the endpoint trial
  from decision 0676. PathP is a rigid type former. When solving a local
  signature, prune dependencies of its endpoint metavariables on later
  variables outside the signature's scope.
- Wait for a later operand to determine whether a lambda is a function or
  a path. In the introduction of a subtype of a path, the expected carrier
  already determines the domain and endpoints. A partial path inferred
  from a subtype needs to agree with its type where its face holds.
  Applying this last rule to arbitrary partial elements lost the level
  of primPOr in chapter 45 example 45. Keep ordinary inference for those.
- A local function with a hole for its signature can acquire a path type
  from its next use. Retry its clauses in the original scope before the
  block ends. The enclosing definition still checks the deferred goals.

Agda 2.8.0 and agx both check the named reflexive path and the local
zero path tests, and both reject the reversed arbitrary loop and the
local successor body. A missing identifier in a delayed clause also
fails. The pinned module checks all 59 definitions. The next failure
is a path into the no-eta record Iso.
[Corpus and timing evidence](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#groupoid-laws)
