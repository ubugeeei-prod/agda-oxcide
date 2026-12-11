# 0296 Infer result families before later lambdas

In a dependent application such as `zip _,_ (λ f g p → …)`, the
expected result family gives the lambda its last parameter type. Checking
the lambda in isolation would require discovering a function at a type
family applied to an unknown pair.

When an application has a later written lambda, the comparison can look
through the earlier operand's function telescope. A flexible final type
allows the existing typed placeholder to keep the earlier operand in
dependent argument types. Compare the expected family before checking
the lambda and then verify the placeholders with the checked operands.
Use binder levels when inspecting function types, since inspection needs
neither a new scope nor a telescope of local names.

[Corpus and timing results](../bench/history/2026_12_11_later_lambda_families/README.md)
