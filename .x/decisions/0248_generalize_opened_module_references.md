# 0248 Generalize variables captured by opened module references

Module applications inside a signature create aliases whose bodies can
capture metavariables from that signature. A reference to an alias names
its wrapper. Abstracting the metavariables visible in the signature
would leave the captured ones frozen in the wrapper.

Track the aliases created while checking the signature. At their use
sites, evaluate and quote the reference in the lexical context so those
metavariables appear in syntax and become hidden arguments. Keep the
checked reference type and continue using shared wrappers outside the
signature. Allocate the set of aliases only when the signature applies
a module. Evaluation and quotation use the checker's resource limits.

A regression case imports a projection through a nested public opening,
uses it under a later function parameter, and passes the resulting proof
at a concrete instance of the generalized record. A separate case rejects
a proof about a distinct generalized record. The colocated witness passes
Agda 2.8.0 and agx.

[Corpus and timing results](../bench/history/2026_12_11_generalized_module_aliases/README.md)
