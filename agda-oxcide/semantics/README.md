# Shared semantic infrastructure

Own resolution, elaboration, checking, checked terms, and semantic queries here.
Checking and proof assistance use the same type checker. Formatting and linting
may query semantic information without depending on native compilation. Language
server requests retain the same source origins and snapshot ownership as other
services. Native lowering consumes checked terms after these stages succeed.

| Component | Responsibility | Public library |
| --- | --- | --- |
| `typing` | Bounded dependent Pi/lambda checking and semantic conversion | `agx-semantics.typing` |
| `core` | Terms, values, case trees, levels, conversion, and metavariables | `agx-semantics.core` |
| `scope` | Namespaces, fixities, and mixfix operator resolution | `agx-semantics.scope` |
| `library` | Embedded sources of the builtin modules | `agx-semantics.library` |
| `elab` | Implicit arguments, case trees, with/rewrite, positivity, and termination | `agx-semantics.elab` |
| `structural` | First-generation resolution and structural constructor clauses over `typing` | `agx-semantics.structural` |

Keep specifications and tests beside each implementation. A checked mathematical
model does not establish executable refinement; document the current proof
boundary and unsupported language features explicitly.
