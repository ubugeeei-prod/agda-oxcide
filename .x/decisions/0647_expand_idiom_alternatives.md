# Expand idiom bracket alternatives

Agda 2.8.0 parses ASCII and Unicode idiom brackets as an ordered list
of alternatives. The compact empty forms `(|)` and `⦇⦈` expand to
the name `empty`. For nonempty brackets the scope must provide `pure`
and `_<*>_`, including when an alternative has no arguments. Multiple
alternatives also require `_<|>_` and combine from the right, regardless
of that operator's declared fixity.

Store the alternatives in source order in the concrete tree and leave
the tokens and their spans intact. Lift each application with the
existing mixfix machinery, then build calls to the choice operator
directly. Report naked sections and hidden or instance arguments at
the bracket boundary. Parenthesised inner applications still go through
ordinary elaboration.

Pinned Agda accepts the existing empty and choice fixtures and the
right-association proof with nested ASCII and Unicode brackets. It
rejects a singleton whose scope provides `pure` alone. Before the
change agx rejected the three accepted fixtures and accepted the
singleton. The new checks match all four results.

[Idiom brackets in the Agda manual](https://agda.readthedocs.io/en/v2.8.0/language/syntactic-sugar.html#idiom-brackets)

[Idiom and standard-library measurements](../bench/history/2026_12_12_idiom_brackets/README.md)
