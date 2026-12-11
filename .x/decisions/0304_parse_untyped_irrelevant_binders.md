# 0304 Parse untyped irrelevant binders

Quantifiers and lambdas accept an irrelevance marker before a name, a
group of explicit names, or a group of implicit or instance names. Pass
the marker to elaboration with the visibility and optional erasure
annotation. Typed binders and patterns keep their existing parsing paths.

Check that an inferred hidden argument can occur in an irrelevant type
position and that returning its value in a relevant position fails. The
Agda 2.8.0 parser uses the same marker on domain-free binders.

[Agda 2.8.0 irrelevance](https://agda.readthedocs.io/en/v2.8.0/language/irrelevance.html)
and [corpus and timing results](../bench/history/2026_12_11_untyped_irrelevant_binders/README.md)
