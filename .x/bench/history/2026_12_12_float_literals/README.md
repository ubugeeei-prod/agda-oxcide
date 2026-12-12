# Floating-point syntax and checking

The [exponent control](exponent.csv) compares df483268 with exponent
recognition enabled on the same pinned OxCaml dev build. Each fresh
process checked Data.Nat.Properties with the standard library source
directory on the include path. All runs succeeded with identical output
for 2,099 definitions. After two warmup pairs, ten pairs alternating
launch order on Apple M2 Max gave 426.55 and 427.74 ms median wall time.
This small increase overlaps the spread of both sets of samples.

The [reduction control](reduction.csv) compares 17d434af and the binary64
evaluator with the same procedure. Median time rose from 405.99 ms to
408.68 ms, including two slower samples above 420 ms for the new binary.
The previous binary rejected the float cases before completing their
checks. The 24 new equations in library.agda instead provide an output
comparison against Agda 2.8.0 with double checking.
