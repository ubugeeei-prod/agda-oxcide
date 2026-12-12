# Floating-point syntax and checking

The [exponent control](exponent.csv) compares df483268 with exponent
recognition enabled on the same pinned OxCaml dev build. Each fresh
process checked Data.Nat.Properties with the standard library source
directory on the include path. All runs succeeded with identical output
for 2,099 definitions. After two warmup pairs, ten pairs alternating
launch order on Apple M2 Max gave 426.55 and 427.74 ms median wall time.
This small increase overlaps the spread of both sets of samples.
