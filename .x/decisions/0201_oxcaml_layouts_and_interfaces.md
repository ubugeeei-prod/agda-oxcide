# OxCaml layouts, iteration, and interfaces

The 40 extension pages in the [reading inventory](0122_oxcaml_documentation_and_performance_contracts.md#reading-inventory)
still match the current official source tree at `5bf53c6e`. Revisit the
sections on small numbers, kinds, block indices, comprehensions, labeled
tuples, immutable arrays, mutable variables, polymorphic parameters, module
strengthening, and diagnostics using the project compiler pin `5.4.0-ox9`
(`5b5f19c`) on arm64 macOS. Runnable snippets live in
[Data layouts and iteration](https://github.com/mizchi/skills/blob/main/oxcaml/references/oxcaml_layouts.md)
and [Compiler checks and module composition](https://github.com/mizchi/skills/blob/main/oxcaml/references/oxcaml_extensions.md).

## Measure the actual buffer and construction

Record `Gc.allocated_bytes ()` around each construction with native
`-g -O3` and check the resulting values. These heap deltas include fixed
measurement overhead.

| Experiment | Native heap bytes | Consequence |
| --- | ---: | --- |
| 4,096 initialized tagged `int8` slots | 32,856 | A tagged narrow element still takes a word per array slot. |
| 4,096 initialized packed `int8#` slots | 4,184 | The packed array saves storage. Signed and unsigned reads of the last byte produced −1 and 255. The pin's ordinary `Array.make` rejects this layout. |
| 4,096 initialized bytes in `Bytes` | 4,192 | The byte-oriented representation is already compact. Compare complete access paths before changing [lexer storage](../../agda-oxcide/syntax/lex/lex.ml). |
| 64 × 64 integer table with `Array.init` | 32,856 | A simple pre-sized baseline. |
| Same table with one `for … and …` comprehension | 32,856 | Fixed size matches the baseline allocation. |
| Same table with nested `for` clauses | 98,408 | Growth and trimming add allocation even though the output matches. |

The comprehension default is disabled on the pin. The experiment enabled
`-extension-universe beta` for the probe. The measurements cover storage
and construction. Throughput and project-wide impact remain to be measured.
[Small numbers](https://oxcaml.org/documentation/miscellaneous-extensions/small-numbers/) · [Comprehension details](https://oxcaml.org/documentation/comprehensions/details/)

## Check interface behavior

| Feature | Checked against the pin | Project example |
| --- | --- | --- |
| Abstract kinds | A client embeds the actual `Inline.t` and reads bytes under `[@zero_alloc strict]` with `-opaque`. Erasing the kind from the interface rejects the product layout. | [`Inline.t`](../../lib/text_inline/inline.mli) exposes just enough layout for callers while its fields remain private. |
| Labeled products and block indices | A strict accessor reads the labeled width. A wrong label is rejected. A typed index reads an unboxed nested endpoint and rejects a different containing type. | Use labels on same-type results when they prevent confusion. Use typed field indices when the selector must be passed as data. |
| Immutable arrays and local counters | Array assignment to an `iarray` is rejected. Existing worker and allocation checks exercise immutable publication and local loop counters. | [`Parallel.map_with`](../../lib/parallel/parallel.ml) publishes immutable inputs and stores results in atomic cells. |
| Polymorphic parameters | One typed callback returns both a string and an integer for distinct GADT requests. Erasing the annotation rejects the second request. | [`Cli_io.reader`](../../agda-oxcide/bin/cli_io.mli) uses a polymorphic record field when it needs to store the capability. |
| Module strengthening | A narrower `Source with Owned` view accepts a value produced by `Owned`. Replacing the signature with bare `Source` loses the equality. | Use a manifest equality when code using a module view must exchange the original module's values. |
| Custom diagnostics and templates | A failing kind constraint reports its attached `[@error_message]` at the constraint site. A separate function application can report just the underlying kind mismatch. The compiler alone rejects `let%template`. | Keep runtime input errors typed. Follow the production dependency policy for PPX examples. |

[Kinds](https://oxcaml.org/documentation/kinds/intro/) · [Block indices](https://oxcaml.org/documentation/unboxed-types/block-indices/) · [Polymorphic parameters](https://oxcaml.org/documentation/miscellaneous-extensions/polymorphic-parameters/) · [Module strengthening](https://oxcaml.org/documentation/miscellaneous-extensions/module-strengthening/) · [Custom diagnostics](https://oxcaml.org/documentation/miscellaneous-extensions/custom-error-messages/)
