# Report warnings declared by imported modules

Store a module's last `WARNING_ON_IMPORT` message in its checked interface.
Decode it with the ordinary string-literal decoder. Each source import
reports `UserWarning` at the start of Agda's corresponding import, including
the name for a plain aliased import and the `import` keyword for an applied
import. The importing module's options determine suppression and severity.

Charge enabled messages against the checking budget by byte length. Capture
a reusable imported check before the importing source's warning-reporting
cost, so cold and restored checks pay that cost once per occurrence.
Preserve the existing conservative error when `UserWarning` is fatal and
an imported interface might trigger an undecided `WARNING_ON_USAGE`.
Propagate that flag through the import graph; keep import warning messages
local to the modules that declare them.

Pinned Agda 2.8.0 reports `Deprecated: Use Impossible instead` at `1:1`
in `WarningOnImport.agda`. The acceptance inventory now requires that
category and position. Checker tests cover escaped and repeated messages,
applied and aliased imports, suppression, selective fatal warnings, resource
exhaustion, and both checked-import caches.

`WARNING_ON_USAGE` emission and CLI display of warnings from transitive
sources remain open. `AppliedImportDeprecatedModule.agda` also needs support
for applying modules without a parameterized export. The existing pragma
lexer still treats a closing delimiter inside a quoted message as the end
of the pragma.
