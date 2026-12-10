# 0274 Elaborate literal converters

Recognize signed integer spellings and pass their magnitude to `FROMNEG`.
A negative zero has magnitude zero and uses the rule for naturals.
Use `FROMNAT` and `FROMSTRING` when an unqualified name refers to the bound
definition. Renamed imports count, and qualified imports alone leave the
native literal type available. A negative literal uses the imported
`FROMNEG` even when its name is qualified.

Store converter identifiers in the current module's interface view. An
already loaded module can supply a converter only through a local binding
or an import. Track known names for definitions that have been renamed,
then check those names in the active scope. This bounds an unqualified
lookup by the number of alias spellings for that definition. Names from
unrelated scopes cannot enable a converter.

Elaborate the conversion with the ordinary application checker. Its operand
is the raw literal, so it is checked against the converter's domain and
bypasses literal overloading. Existing implicit and instance insertion
supplies the converter's other arguments. Patterns keep their natural
constructor semantics.

Embed the `FromNat`, `FromNeg`, and `FromString` modules with explicit
projections from their record instances. Source definitions that bind a
converter with unapplied module parameters still require support.

[Agda 2.8.0 literal overloading](https://agda.readthedocs.io/en/v2.8.0/language/literal-overloading.html)
and [corpus and timing results](../bench/history/2026_12_11_literal_converters/README.md)
