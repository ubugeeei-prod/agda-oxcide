# Report warnings after constructor disambiguation

Use the constructor chosen by the expression checker or by a refined
pattern. Preserve the written reference through operator parsing,
postponement, and synonym expansion so a warning on an expanded constructor
names the caller's source position.

Agda resolves unambiguous names while reading declarations. For overloaded
constructors, it looks up usage warnings after scope checking, when even
later pragmas are visible. Record the selected identities of overloaded
uses and report them with the module's final usage-warning table. Charge
the check budget for recording each selection and for the bytes of each
distinct emitted message. The parser records whether the source contains
an import or pragma. A source with neither cannot acquire a usage-warning
attachment, so its overloaded uses need no recording. Index reported user
messages by token so repeated
case-tree visits do not scan earlier diagnostics or emit the same message
again.

Pattern synonyms have their own identities in the checked session. Keep
these in the import snapshots and store pragma attachments in the same
interface as attachments to definitions. An unambiguous synonym expression
reports its own warning; a synonym pattern reports the warnings of the
candidates used to expand it. Disambiguating constructors in the expansion
can report a separate warning at that same source position.

The pinned Agda 2.8.0 `Issue3734.agda` fixture has fifteen user warnings at
thirteen positions before the repeated summary. Direct comparison with agx
matches their messages and start positions, including a use before its
pragma and distinct messages at two synonym occurrences. The upstream
inventory requires every position. The checker regression compares exact
messages for both reports at one synonym expression and one synonym
pattern, and checks that a warning on a different constructor stays absent.
Warnings in unreachable branches, fatal usage warnings, and CLI reporting
from transitive source files remain separate compatibility work.
