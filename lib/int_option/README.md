# Reserved-value integers

`Int_option.value` preserves every native integer except `max_int`.
`Int_option.t` uses that value to represent absence in one immediate word.
Use `of_int` to check an integer, `get` to obtain its present value, and
`matches` to look up that identity in optional storage.

The incremental engine reserves the maximum identity at allocation time and
stores optional identities in its fixed membership window. Both types retain
the native integer representation. The compiler checks the allocation
contracts, and the Agda model proves that encoding and decoding a bounded
nonnegative identity or the reserved maximum round-trips.
