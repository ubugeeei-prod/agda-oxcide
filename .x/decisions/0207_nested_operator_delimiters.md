# 0207: Retry shared operator delimiters when the initial parse fails

The closing part of an outer operator can also start a complete multi-part
operator inside its hole. Treating the first occurrence as a delimiter can
leave an otherwise valid expression only partially parsed. This happens in
the standard library when a backwards reasoning step contains an infix
function application using the same opening symbol.

Keep the initial parse's delimiter preference. If it cannot consume the
whole sequence and saw such a collision, retry allowing a multi-part
operator to start at the delimiter. Both attempts share the original step
budget. The regression checks an ordinary delimiter, a nested use, and a
missing enclosing delimiter. The colocated Agda example reduces to the
expected value in both checkers.
[Corpus and timing results](../bench/history/2026_12_11_nested_operator_delimiters/README.md)
