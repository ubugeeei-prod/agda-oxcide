# Build JSON containers in input order

`Json.parse` built each array and object twice, first in reverse order and
then in the order exposed to consumers. Use OxCaml's tail recursion modulo
cons transformation to build the final list as we consume each separator.
The transform keeps the number of live stack frames independent of the
number of siblings. Each element still finishes parsing before we inspect
its separator. Only nesting spends depth. Names and values still spend
separate nodes, and a failed parse never exposes a partial list.

A standalone probe with the pinned compiler built a million elements from
a local cursor. The JSON tests cover 99,999 array entries and 49,999
ordered fields with repeated names at depth one, along with errors after
a valid prefix and the next smaller node budget.

The first trial improved allocation but made a short document change
slower. Keep the list change together with a whitespace scan that returns
the byte it stopped on. Bytes above ASCII space cannot start JSON whitespace.
For other bytes the scanner consumes only space, tab, CR and LF. NUL still
reaches the grammar and cannot silently terminate input.

[Paired measurements](../bench/history/2026_12_12_text_optimization/README.md)
cover both synthetic language server messages and wide containers. They
measure the public parser. The effect on complete editor requests remains
open.
