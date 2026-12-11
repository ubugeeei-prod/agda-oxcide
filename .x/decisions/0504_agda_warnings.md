# Agda's warnings, and --warning=error per warning

agx ignored Agda's benign warnings and refused every module that set
`--warning=error` (`-Werror`, `-W error`), as
[decision 0481](0481_typed_pragma_options.md) recorded. Agda 2.8.0 makes an enabled
warning fatal under that option, so agx could not accept such a module
without risking a module that Agda rejects. Owned feature cases in ch07, ch13,
ch15, ch20, ch21, ch25, ch27, ch38, and ch41 rely on the option.

## Rule

[`Warnings`](../../agda-oxcide/semantics/elab/warnings.mli) mirrors
`Agda.Interaction.Options.Warnings`: the 157 warning names, spelled as Agda's
flags, the error warnings, the usual and exact-split sets, and the `-W`
updates (`error`, `noerror`, `all`, `warn`, `ignore`, `X`, `noX`). An unknown
flag, or turning off an error warning, is Agda's `WarningProblem` warning.
[`Options`](../../agda-oxcide/semantics/elab/options.mli) carries the mode.
`--exact-split` changes the exact-split warnings where it is written, and
`--termination-check`, `--positivity-check`, `--allow-unsolved-metas`, and
`--allow-incomplete-matches` govern their warnings as Agda's
`checkPragmaOptions` does.

The checker raises a warning through `Session.warn`, which mirrors Agda's
`warning`. Under `--warning=error` a warning that the current mode enables
stops the check with `[Name] message`. Otherwise it is kept in the module's
state, not in any global, and travels in the module's interface. As in
Agda's `applyFlagsToTCWarnings`, only the warnings that the module's final
options enable are shown. Option warnings are raised under the mode before
their pragma, as Agda raises them. `agx check` prints a checked module's
warnings to standard error with warning severity and keeps exit status 0.
The language server publishes them with severity 2.

agx reports these warnings where Agda does:

- Option warnings: `OptionRenamed` and `WarningProblem`.
- The nicifier's syntactic warnings, found by
  [`Declaration_warnings`](../../agda-oxcide/semantics/elab/declaration_warnings.ml)
  in one pass over each block: empty `abstract`, `private`, `instance`,
  `mutual`, `postulate`, `primitive`, `variable`, `field`, and `macro`
  blocks, empty `where` blocks, `private`, `abstract`, and `instance` blocks
  without effect (Agda's `mkPrivate`, `mkAbstract`, and `mkInstance`,
  including `private` in an anonymous where block), `open` and `import` in
  such blocks, hidden generalizable variables, and fixity or syntax
  declarations for names that the block does not declare.
- `UselessPragma` for an `OPTIONS` pragma after the start of the file.
- `InstanceWithExplicitArg` and `WrongInstanceDeclaration` when an instance
  declaration is registered.

Every other benign warning is undecided.
[`Warning_triggers`](../../agda-oxcide/semantics/elab/warning_triggers.ml)
names, for each, the syntax around which Agda can raise it: a keyword, a
pragma, an attribute `@`, a dot, instance braces, a literal, or an absurd
pattern. When the module's mode makes such a warning fatal and the source
contains its syntax, the module is refused as `unsupported: --warning=error,
as agx does not decide the warning X`. A warning that can arise anywhere
(`PatternShadowsConstructor`, `UselessPragma` at other pragmas,
`CoverageNoExactSplit`) refuses every module that makes it fatal. Instance
blocks in a datatype or record are refused through `Session.undecided`,
because agx does not check those instances as Agda does. Warnings that Agda
cannot raise in a module agx checks are decided: those of backends,
libraries, cubical Agda, and refused primitives or options, and
`DeprecationWarning`, which Agda 2.8.0 never raises.
`InversionDepthReached` is treated as decided: Agda raises it only when
injectivity inversion exceeds its depth, in an inversion loop on unsolvable
constraints.

## Evidence

- Pinned Agda 2.8.0 probes fixed the timing: `{-# OPTIONS -Werror -WnoFoo #-}`
  is accepted with a `WarningProblem` warning, while `-Werror` in an earlier
  pragma makes it fatal. `-WnoWarningProblem` later in the same pragma hides
  the warning, so shown warnings follow the final mode.
- A run of agx over the 1,849 modules of Agda's `test/Succeed` compared the
  warnings agx shows with each module's `.warn` file. agx shows no warning
  that Agda does not. With `-Werror` prepended to every module, agx accepts
  none of them: each is refused or rejected.
- Unit tests beside the code: `warnings_test.ml`, `warning_triggers_test.ml`,
  `declaration_warnings_test.ml`, and the option and pragma tests.
- [`warnings.agda`](../../agda-oxcide/semantics/elab/warnings.agda) proves
  that `noerror` makes nothing fatal and that removing an error warning leaves
  the mode unchanged.
  [`warning_triggers.agda`](../../agda-oxcide/semantics/elab/warning_triggers.agda)
  proves that a module that is not refused can meet no fatal undecided
  warning. These are specification proofs about models, not about the OCaml
  code.
- The feature cases that use `--warning=error` stay refused, now naming the
  undecided warning, until `PatternShadowsConstructor` and the warnings of
  each case are decided.

## Which warnings reject a module

[`warnings.agda`](../../agda-oxcide/semantics/elab/warnings.agda) also models
a check as a sequence of option updates and raised warnings, following
`warnings'` in Agda 2.8.0's `TypeChecking/Warnings.hs`. A warning raised
under a mode with `--warning=error` that enables it stops the check. Any
other warning is kept, and a kept error warning rejects the module at the
end, as `classifyWarnings` does. For a fixed mode:

- `rejects-under-error`: under `--warning=error`, when the mode enables every
  error warning (`ErrorsOn`), the module is rejected exactly when it raises
  an enabled warning.
- `rejects-without-error`: without it, exactly when it raises an error
  warning.
- `benign-under-error`, `error-under-error`: a warning is fatal under
  `--warning=error` exactly when it is enabled, and every error warning is.
- `apply-errors-on`: every `-W` update keeps `ErrorsOn`, provided the named
  sets it installs contain the error warnings. Agda's `all`, `warn`, and
  `ignore` do, and `-WnoX` refuses an error warning.

So `--warning=error` keeps the error warnings errors and turns exactly the
enabled benign warnings into errors. The model omits the options that
conform warnings to themselves, such as `--allow-unsolved-metas`, which can
disable error warnings, and which warnings are shown. It is a
specification proof, not a proof about `warnings.ml` or `session.ml`.

The `declaration_warnings_test.ml` case "should reject modules as the
warning rejection model" checks five modules. An empty `postulate` and an
empty `private` block under `-W ignore -WEmptyPostulate` are rejected with
`-Werror` and accepted with one shown warning without it. Under
`-W ignore -Werror` nothing is enabled, so the module is accepted with no
warning. A missing definition, an error warning, is rejected with and
without `-Werror`. Pinned Agda 2.8.0 gives the same five answers. This is a
conformance test on five modules, not a refinement proof.

## Open questions

- Decide `PatternShadowsConstructor`, `UselessPragma` at the remaining
  pragmas, `CoverageNoExactSplit`, `UnreachableClauses`, `UserWarning`, and
  the opaque warnings, which the feature cases need.
- agx rejects some modules that Agda accepts with a warning, such as an
  absurd clause with a right-hand side or a record expression with an unknown
  field. Under `--warning=error` both reject; without it agx is stricter.
