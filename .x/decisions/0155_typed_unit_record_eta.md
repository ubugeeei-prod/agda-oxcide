# Apply unit record eta with a known argument type

Ordinary conversion still runs first and may solve the type parameters of
the constructor being checked. If conversion fails between applications
of the same datatype, the typed entry point reads the datatype's
telescope in application order. Two distinct bare variables agree when
the corresponding domain is a fully applied, defined eta record with
zero projections. Other arguments still need ordinary conversion, and the
result of the telescope must be a sort.

This rule uses the domain established by typing the arguments. It applies
both in elaboration and when rechecking a core term. Untyped comparison,
arbitrary neutral values, nonempty records, and records with disabled eta
retain their prior conversion behavior. The first eta directive sets the
record policy, as in upstream Agda. Coinductive records remain unsupported.

The safe specification covers ordinary and parameterized fieldless records.
Executable cases also check nonempty records, records with disabled eta
and duplicate directives, one-constructor datatypes, and an unknown domain.
The pinned standard-library `Data.Unit.Properties` now checks all 12
definitions, including its proof that any two unit values are equal.

[Agda record eta rules](https://agda.readthedocs.io/en/v2.8.0/language/record-types.html#eta-expansion)
