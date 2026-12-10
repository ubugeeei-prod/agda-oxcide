# 0281 Check operator sections with open ends

Recognize a mixfix expression such as `_∙[ i ]_` as a single argument.
Its middle operands stay in their original order. Elaborate the outer
holes as two explicit lambdas, left to right. Use the expected domains
when they are available and infer them when the section is applied.
Patterns still disallow sections.

The operand types come from regular operator elaboration, including
type-directed disambiguation. Parsing reuses the existing bounded search
for operator delimiters. Only tokens that open a left hole need to try
closing a section with a right hole. Namespace-qualified multipart
sections remain a separate extension.

[Agda mixfix operators](https://agda.readthedocs.io/en/v2.8.0/language/mixfix-operators.html)

[Corpus and timing results](../bench/history/2026_12_11_open_operator_ends/README.md)
