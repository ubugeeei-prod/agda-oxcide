# Pinned standard library acceptance

The report contains one fresh `agx check --diagnostics compact` invocation for
each `.agda` module under the pinned standard library's `src` directory, using
that same directory as the include root. Eight subprocesses ran concurrently,
each with a 30-second timeout and a 64 KiB output limit. All 1,187 outcomes are
retained in [results.json](results.json), including failures. 172 were accepted;
none timed out, exceeded output limits, or reported resource, I/O, or internal
failures. Acceptance does not imply equivalence with upstream on rejected files
or language completion.

The fixture revision is `2a5a0dec0a3cb5c87468ce101388a513d39dbf10`.
The development-profile executable has SHA-256
`145ee6e69aa413cea1a9675f34f4b0f6bfbb6f0b6917875118f2a04e18b6a60b`.
Collection observed HEAD `d6e56eb0ca2e1837d7ec8570034af5029a02b659` with the
diagnostic implementation in the working tree; those compiled sources were
subsequently committed as `4038cb23ae0ceae8773633a108558fc38e5b54e7`.
The report preserves both facts. This is a dated snapshot, not a claim that each
future commit has rechecked the entire corpus.

The report contains paths, command outcomes, and diagnostic excerpts, without
copying fixture source. Fixture licensing remains documented in the
[manifest](../../../fixtures/manifest.json) and retained upstream notices.
