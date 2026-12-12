# Keep the declared telescope of a module

Agda checks a module application against the module's declared telescope.
An empty module and a module with only private members still take their
declared arguments. A child module can declare additional parameters of
its own.

Store the checked telescope in the module's scope as a closed term with
the length of its ambient prefix and its own arity. The scope also
records the originating section and its ancestors. A directive that
filters names keeps the telescope. Re-exporting a module adjusts which
ambient parameters the caller supplies, and an import carries the
telescope in its checked interface.

The ordinary application checks arguments once against the telescope and
shares them with the copied definitions. It also substitutes the values
into the telescope of the applied module and its declared descendants.
The alias's own parameters precede those that remain from its target,
including when it gives the target zero arguments. A copy receives a
new section identity so that a subsequent application can identify its
own nested modules. Names passed on from an unrelated module keep their
original telescope. Synthetic scopes with a definition that carries
their parameters can still use that definition's type.

The fixtures check partial applications, aliases and filtering, as well
as a dependent child telescope and a child whose parameters cannot be
given to its parent. The upstream accepted suite includes `Issue6931`,
with the two source files it imports. `Issue6325.agda` progresses past both
empty module applications. Its next diagnostic concerns an unreachable
clause that the checker has yet to check.

[Parameterized modules in the Agda manual](https://agda.readthedocs.io/en/v2.8.0/language/module-system.html#parameterised-modules)

[Module application and standard-library measurements](../bench/history/2026_12_12_module_telescopes/README.md)

[Follow-up decision for the unreachable clauses in Issue6325](0651_check_unreachable_clause_bodies.md)
