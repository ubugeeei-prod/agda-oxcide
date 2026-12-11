# Content-Length budget guard

`Json_rpc.content_length` folds decimal digits into `length` and checks
each step before multiplying:
`length > max / 10 || (length = max / 10 && digit > max mod 10)`.
The guard avoids computing `length * 10 + digit` when that would exceed
the budget, so the multiplication cannot overflow and the result never
exceeds `max_bytes`.

The colocated specification in
[`json_rpc.agda`](../../lib/json_rpc/json_rpc.agda) takes the budget as
`q * 10 + r` with `r < 10`, which is what `/` and `mod` produce for a
nonnegative budget, and proves:

- `rejects-sound` and `rejects-complete`: the guard rejects a step exactly
  when `length * 10 + digit` exceeds the budget.
- `read-sound`: an accepted digit string reads as its decimal value and
  stays within the budget.
- `read-complete`: every digit string whose decimal value is within the
  budget is accepted in full, including leading zeros.

This is a specification proof about the digit loop over unbounded
naturals. It does not prove that OCaml's `/` and `mod` return `q` and
`r`, and it does not model trimming, nondigit rejection, or the header
grammar. The executable conformance test "should admit exactly the
lengths within every small budget" checks every budget from 0 to 120
against every value from 0 to 130, with and without leading zeros, and
the `max_int` boundary.
