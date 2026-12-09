# 0062: Namespaces and mixfix resolution outside the grammar

## Decision

Add `agda-oxcide/semantics/scope`: persistent namespaces with fixities and
nested modules, and a precedence-climbing resolver for raw operator
applications. The entity type is abstract.

## Rationale

Which tokens are operator parts depends on the names in scope at each point of
a file, including operators declared a few lines earlier. The parser therefore
leaves applications raw (decision 0059) and this component resolves them when
the elaborator knows the scope.

Keeping the resolver independent of the kernel lets it be tested with plain
strings as atoms.

## Evidence

Named cases cover part splitting, precedence, associativity, prefix, postfix,
closed and general mixfix operators, failures, shadowing by bound names, and
module nesting. `scope.agda` is checked by upstream Agda 2.8.0 and by the new
elaborator.

## Open questions

- Non-associative chains and mixed associativity are accepted and grouped left.
- Operator sections are not parsed.
