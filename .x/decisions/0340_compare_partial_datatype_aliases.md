# 0340 Compare partial datatype aliases

Treat a checked datatype head as a function while its instantiated
telescope is still a Pi type. When it is compared with a checked function
head, compare both binders and instantiate both codomains with the same
fresh argument. Then apply the two heads to that argument and compare the
results. Two distinct datatype heads have a definite nominal mismatch.

In solving mode, the mixed comparison uses ordinary equality for its
telescope. A universe equality can remain postponed until the applications
determine the datatype parameter it mentions. The same equality must still
succeed during the normal retry before the declaration is accepted.

The safe Agda examples exercise a dependent telescope and a datatype whose
partially applied alias determines an implicit universe. The native tests
compare both head orientations and reject a changed argument or a distinct
datatype. Agda 2.8.0 also rejects an alias that ignores the fresh index after
its universe and predicate have been determined.

The pinned `Data.List.Membership.Setoid.Properties` progresses from
`∈-concat⁺` at 248:15 to the dependent cartesian-product comparison at
333:31.

The [compatibility replay and performance samples](../bench/history/2026_12_11_partial_datatype_aliases/README.md)
record affected roots, first diagnostics, and costs on accepted controls.

[Agda 2.8.0 function eta equality](https://agda.readthedocs.io/en/v2.8.0/language/lambda-abstraction.html#eta-equality)
