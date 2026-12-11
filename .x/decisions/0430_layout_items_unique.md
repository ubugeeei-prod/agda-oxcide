# Layout items are the unique shaped split

[`parse.agda`](../../agda-oxcide/syntax/parse/parse.agda) models a
layout block as its lines, each marked as starting an item (on the
block column) or continuing the previous one. `items-lossless` already
proved that splitting into items loses and reorders no line. That alone
would also hold for a split that, say, kept every line apart.

The file now proves the rest of the specification:

- `items-shaped`: every item is one first line followed only by
  continuation lines, and every item after the first starts on the block
  column.
- `items-unique`: any lossless split with that shape is the one `items`
  computes.

Together these say that `items` is the only lossless split with that
shape. The model still takes each line's classification as given. It
does not cover how the native parser reads columns, tokens, or layout
keywords. This is a specification proof about the model, not a
refinement proof of `parse.ml`. The native layout tests exercise the
parser. No new executable test was added.
