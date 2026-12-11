# Report usage warnings by definition identity

Attach `WARNING_ON_USAGE` messages to the resolved definition identity.
The same warning then applies to an imported, qualified, or renamed use of
the definition. A locally bound spelling does not refer to that definition.
Warn at the written reference in expressions, including unambiguous
constructor terms and field projections. The usage table is allocated on
first registration. A successful lookup charges the reporting budget once
per source token and definition.

An interface keeps the warnings its own pragmas attach. Each importer
constructs its own view by replaying imported interfaces. Preserve Agda's
precedence: the first imported attachment has priority over later
attachments, including the importing module's local attachment. Replacing
an attachment within a module updates its own table for subsequent uses.
The serial and concurrent checked-import cache tests assert that restored
checks report the same messages and have the same remaining steps.

`WarningOnUsage.agda` now checks `UserWarning`, `UselessPragma`, and
`NotInScope` at Agda's recorded positions. `WarningOnUsage2.agda` checks
the use after opening the defining module. `WarningOnImport.agda` checks
both the import and the reference at distinct locations.

Pattern synonyms, overloaded constructor disambiguation, and names
introduced by module application remain open. Under a fatal
`UserWarning`, the checker still conservatively refuses these pragmas and
imports that expose them. CLI reporting still presents the root source's
warnings.
