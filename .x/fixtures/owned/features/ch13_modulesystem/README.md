# Chapter 13: Module system

Cases for the [module system](../../../git/agda/doc/user-manual/language/module-system.lagda.rst)
page of the Agda user manual, in the page's section order. Each case states
its expected Agda 2.8.0 outcome in its header. `ex33_exported_definitions`
is the file-level module that the import cases use.

| Case | Expect | agx | Shows |
| --- | --- | --- | --- |
| `ex01_nested_modules` | accept | accept | Nested modules see the enclosing module's names. |
| `ex02_qualified_access` | accept | accept | Qualified names reach into a submodule. |
| `ex03_reject_unqualified_outside` | reject | reject | Short names need `open`. |
| `ex04_opening_submodule` | accept | accept | `open B` adds short names and keeps qualified ones. |
| `ex05_local_opening_clause` | accept | accept | `where open B` scopes the names to one definition. |
| `ex06_ambiguous_names_unused` | accept | accept | Ambiguous short names are fine until used. |
| `ex07_reject_ambiguous_name_use` | reject | reject | Using an ambiguous short name. |
| `ex08_privatedefinitions` | accept | accept | Private helpers still compute through public definitions. |
| `ex09_reject_privatename_outside` | reject | reject | A private name has no name outside its module. |
| `ex10_selected_names` | accept | accept | `using (xs) renaming (ys to zs)`. |
| `ex11_reject_unselected_name` | reject | reject | Names outside `using` are not introduced. |
| `ex12_hidden_names` | accept | accept | `hiding (x)` introduces everything else. |
| `ex13_reject_hidden_name_use` | reject | reject | A hidden name gets no short name. |
| `ex14_reject_hide_and_select` | reject | **accept (unsound)** | Hiding and using the same name. |
| `ex15_reject_hide_and_rename` | reject | **accept (unsound)** | Hiding and renaming the same name. |
| `ex16_reject_overlapping_targets` | reject | **accept (unsound)** | `using` and `renaming` targets overlap. |
| `ex17_submodule_directives` | accept | accept | `using (module M)` and `renaming (module M to N)`. |
| `ex18_reject_bare_submodule_name` | reject | reject, for a different reason (`-Werror` unsupported) | A bare submodule name is ignored with a warning. |
| `ex19_datatype_object_or_submodule` | accept | accept | Selecting only a data type's module or only the type. |
| `ex20_reject_hidden_datatype_submodule` | reject | reject | `hiding (module D)` drops `D.c`. |
| `ex21_fixity_change_on_rename` | accept | accept | A renaming assigns a new fixity. |
| `ex22_reexported_names` | accept | accept | `open M public` re-exports names. |
| `ex23_reject_unexported_opening` | reject | reject | A plain `open` does not re-export. |
| `ex24_parameterised_modules` | accept | accept | Module parameters become leading arguments outside. |
| `ex25_constructors_take_implicit_parameters` | accept | accept | Constructors take module parameters implicitly. |
| `ex26_implicit_parameters` | accept | accept | Implicit module parameters stay implicit. |
| `ex27_moduleapplication` | accept | accept | `module SortNat = Sort Nat leqNat`. |
| `ex28_parameterised_application` | accept | accept | `module M1 Δ = M2 terms modifiers`. |
| `ex29_opening_application_shorthand` | accept | accept | `open module M = …` shorthand. |
| `ex30_reject_application_arity` | reject | reject | Arguments must fit the parameter telescope. |
| `ex31_anonymous_modules` | accept | accept | `module _ (A : Set)` is opened immediately. |
| `ex32_reject_applying_anonymous_modules` | reject | reject | An anonymous module cannot be applied. |
| `ex33_exported_definitions` | accept | accept | File-level module imported by later cases. |
| `ex34_plain_imports` | accept | accept | `import M` with qualified use. |
| `ex35_reject_imported_unqualified` | reject | reject | `import` alone does not open. |
| `ex36_opening_imports` | accept | accept | `open import M`. |
| `ex37_imported_alias` | accept | accept | `import M as M’` avoids a local clash. |
| `ex38_directives_on_opening_imports` | accept | accept | Modifiers on `open import` affect only the `open`. |
| `ex39_reject_imported_secret` | reject | reject | Private definitions are not exported. |
| `ex40_reject_missing_source_file` | reject | reject | Importing a module with no source file. |
| `ex41_datatype_modules` | accept | accept | Constructors qualified by their data type. |
| `ex42_recordmodules` | accept | accept | Record modules, applied and opened. |

Not covered: a file whose top-level module name does not match its path,
because the case convention fixes each file's module name.
