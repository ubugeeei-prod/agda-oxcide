# Use independent constraints to infer local records and motives

For a final copattern group in a cubical where block, the use of the
only pending definition can fill holes in its record parameters. This
determines the telescope of a projected function. Check the enclosing
expression once, with all the declarations in scope, and check the
group before returning the result. Keep the usual order for let bindings
and groups with further declarations.

For a type-valued lambda followed by a path proof, a flexible domain
may become a path type once the proof is checked. A point on such a
path must compute at the endpoints. Check the proof first only when
its normalized type does not mention the lambda, then apply both in
source order. The rule is restricted to explicit, relevant arguments.

Agda 2.8.0 and agx accept the local record with a function-valued field
and the substitution over a path of paths. They reject the field
returning a function in place of a Boolean and the substitution with
a constant true path at the varying endpoint. The pinned Equiv and
Fixpoint modules check 134 and 9 definitions respectively. A group
that also needs its own fields to reduce before its use can be checked
may require more general postponement.
[Corpus and control timings](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#local-record-parameters-and-substitution-motives)
