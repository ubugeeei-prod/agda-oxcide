# 0059: Layout-aware concrete syntax

## Decision

Add `agda-oxcide/syntax/parse`, a recursive-descent parser from lossless tokens
to concrete Agda syntax. Nodes carry inclusive token intervals. Layout is
decided inside the parser from token columns rather than by inserting virtual
tokens. Operator applications remain raw atom sequences.

## Rationale

The colocated specifications use imports, mixfix operators, records, `with`,
`rewrite`, `where`, and generalized variables. The earlier `lossless` grammar
covers only signature/definition pairs. Checking the specifications with agx
(Phase 2) needs the full declaration grammar first.

Agda's mixfix grammar depends on the fixities in scope, including operators
declared earlier in the same file. Resolving operators while parsing would
couple the grammar to scope checking, so the parser keeps `Raw_app` sequences
and semantic resolution parses them with the notations it has in scope.

Computing layout from columns keeps the token array lossless and unchanged.
The parser reads the column of the first token after a layout keyword and
treats line-initial tokens at or left of that column as terminating the item.

## Evidence

Every tracked `.agda` specification and owned fixture parses. Named cases cover
sibling/continuation/closing columns, empty blocks, the unindented top-level
module, with/rewrite/where attachment, directives, records, and limits. The safe
model `parse.agda` is checked by upstream Agda 2.8.0.

## Open questions

- `do` notation, `syntax` declarations, record updates, pattern lambda binders,
  reflection, modalities, and named where modules are explicit errors.
- Explicit-brace layout blocks are not parsed.
- `lossless` remains the grammar used by the existing checker until the new
  elaborator replaces it.
