# Check import directives as Agda's scope checker does

`open A hiding (x) using (x)` and `open A using (xs) renaming (ys to xs)` were
accepted. agx applied each part of a directive on its own, so a name mentioned
twice was filtered twice, and a second binding of a target replaced the first.
Pinned Agda checks the directive as a whole in `applyImportDirectiveM`
(`Agda.Syntax.Scope.Monad`), and agx now follows its order:

1. Repeats within `using` are dropped. Agda warns with `DuplicateUsing`.
2. `verifyImportDirective`: a name may not be mentioned twice among `using`,
   `hiding`, and the sources of `renaming`. `x` and `module x` are different
   names. The error is `RepeatedNamesInImportDirective`, and Agda reports it
   before checking that the names exist.
3. Every mentioned name must be exported. Agda only warns with
   `ModuleDoesntExport` and drops the name. agx first rejected the
   directive, having no warning channel. With the warnings that Agda reports
   now collected, it warns, drops the name, and stops only under
   `--warning=error`.
4. `DuplicateImports`: the names that `using` and the targets of `renaming`
   bring into scope may not overlap. A renamed module is a module target.
5. A renaming target that clashes with a name the directive keeps is only
   `ClashesViaRenaming`, a warning. `applyImportDirective_` merges the two
   scopes, so a use of the name is ambiguous. agx now joins the renamed entry
   with the kept one in the same way that opening joins overlapping names.
   Previously the renamed entry silently replaced the kept one.

The feature cases `ch13_modulesystem/ex14`, `ex15`, and `ex16`, together with
the import unit tests, pin the accepted and rejected forms. The oracle confirmed
each of them with pinned Agda 2.8.0.

Open: a renamed module that clashes with a kept module is still joined with it.
In Agda the module name becomes ambiguous (`AmbiguousModule` on `open N`).
agx models modules of one name as a union, so `open N` is accepted there.
