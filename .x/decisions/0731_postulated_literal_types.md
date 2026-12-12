# Bind postulated literal types and specialize string primitives

Agda 2.8.0 accepts CHAR, STRING and WORD64 on postulates of type Set.
Check that type before registering the global in the builtin interface.
Leave the postulate itself unchanged, since another module may import it
without importing the binding. The safe postulate check remains in force.
Reject BUILTIN in a bound context before updating any bindings.

LIST and MAYBE already check both constructor types at binding time.
When checking a string primitive, apply a one-parameter container directly
to its element and supply level zero to a two-parameter container.
Keep the signature comparison, including the exact element type.
The preloaded names in Agda.Primitive also count as prior bindings for
duplicate sort and level diagnostics, even with --no-import-sorts.

Chapter 12 example 9 and chapter 19 examples 5, 6 and 15 now check.
Chapter 19 examples 30 and 34 report duplicate bindings. Tests cover
the wrong universe, parameterized contexts and mismatched list elements.
Agda rejects the corresponding Set₁, bound context and safe CHAR probes.
The special cubical transport rule for primitive types still does not
recognize user postulates registered through this path.
