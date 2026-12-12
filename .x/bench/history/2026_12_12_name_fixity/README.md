# Declared fixity on checked names

[Fresh CLI processes](check_ms.csv) checked Data.Nat.Properties using the
pinned standard library source root on Apple M2 Max. Both binaries were dev
builds with the pinned compiler. The first column uses the binary64 changes
at 56086856. The second adds name fixity to 4a9bb909. The intervening commit
changed only fixtures and documentation. Each run returned exactly the same
successful result with 2,099 definitions. Two warmup pairs preceded ten
pairs alternating the order of the binaries.

Median wall time rose from 387.35 ms to 389.49 ms. The global entry gains
one field for the optional declared fixity. Declarations without a fixity
share the absent value. This makes a fixity lookup independent of the size
of the global store. The ordinary name stamp remains the equality key.
