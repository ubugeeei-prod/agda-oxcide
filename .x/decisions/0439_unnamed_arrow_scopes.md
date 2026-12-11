# Scope metavariables under unnamed arrows

In `A → B`, the unnamed explicit argument is unavailable in `B`.
Keep its slot when elaborating `B` so that de Bruijn positions stay aligned
with the resulting function type. Exclude the slot from metavariable
spines. Named binders and unnamed instance arguments remain accessible.

In `Data.Tree.AVL.Indexed.headTail` and `initLast`, the result type leaves
the record parameter of a projected existential witness implicit. Matching
the tree argument used to put a constructor in the metavariable's spine,
so the checker could not infer the parameter from the witness returned by
the clause. The metavariable now remains over the accessible outer scope.

The records specification extracts an existential witness from an indexed
tree and checks the result by reduction. The declaration tests reject
`Nat → _` when the result would have to infer a type depending on the
unnamed argument, and check the corresponding function with a named
binder. Agda 2.8.0 confirms the unnamed dependency error and checks the
records specification. A separate two-branch control over an explicitly
indexed tree lets agx infer the witness parameter from the clauses.
Agda 2.8.0 leaves it unsolved there and checks the same clauses when the
witness type is supplied explicitly.

The pinned standard library has 1,187 modules. With six parallel checks
the untouched `895b9b8` binary accepts 758 and the candidate accepts 772.
All 758 previously accepted modules report the same definition counts.
Both runs complete every check. Agda 2.8.0 checks all 14 newly accepted
AVL modules. Sixteen of the remaining AVL modules first stop in
`Data/Tree/AVL/Indexed/Relation/Unary/Any.agda:30:13`. The other two first
stop in `Data/Tree/AVL/NonEmpty/Propositional.agda:28:3`.

The native CLI control checks the pinned `Data/Nat/Properties.agda`.
Both development binaries report 2,099 definitions. On Darwin arm64 with
OxCaml 5.4.0+ox, 21 alternating pairs after three warmup pairs yield a
203.8 ms median for each binary. The median paired ratio is 0.998.
[Raw wall times](../bench/history/2026_12_11_unnamed_arrow_scopes/nat_properties_times.csv)
