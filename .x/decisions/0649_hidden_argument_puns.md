# Resolve hidden argument puns in patterns

With `--hidden-argument-puns`, Agda 2.8.0 turns a bare unqualified
variable such as `{n}` into `{n = n}`. The option also applies to
instance patterns. Parentheses, qualification, and an as-pattern keep
the argument positional. The binders of a plain lambda stay positional,
while patterns inside either lambda form can contain puns.

Apply the option when elaborating a hidden pattern argument. Produce the
same named argument and variable that an explicitly named pattern would
produce. Reject a constructor or pattern synonym visible under that
spelling. An enclosing variable can shadow a constructor, and the
existing pattern warning then applies. The concrete tree keeps the
written shorthand, and term arguments still use their ordinary rules.

The fixture suite checks implicits, instances, qualified constructors,
parentheses, as-patterns, both lambda forms, and shadowing. An unknown
label is a hiding error after the telescope runs out. The upstream suite
also checks all three `Issue6325` rejection variants and the accepted
shadowing warning, including their diagnostic positions.

The full upstream `Issue6325.agda` acceptance case reaches a separate
unsupported module application whose target has no definitions. It is
outside the accepted inventory for this change.

[Hidden argument puns in the Agda manual](https://agda.readthedocs.io/en/v2.8.0/language/syntactic-sugar.html#hidden-argument-puns)

[Implicit pattern and standard-library measurements](../bench/history/2026_12_12_hidden_argument_puns/README.md)

[Follow-up decision for module telescopes](0650_keep_module_telescopes.md)
