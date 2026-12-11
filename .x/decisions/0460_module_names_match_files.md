# Module names match their files

Pinned Agda 2.8.0 rejects a top-level module whose name does not match its
file (`ModuleNameDoesntMatchFileName`). It also rejects an import that
resolves to a file declaring another module (`ModuleNameUnexpected`). agx
accepted both: a file `header_mismatch.agda` with `module other_name where`
checked, and `import other` loaded the definitions of `module wrongname`.

## Rule

- A checked file named by a path ending in `.agda` declares the module
  whose dotted name matches the last path components: `module A.B.C` must
  be checked from a path ending in `A/B/C.agda`. The error is reported at
  the module name.
- An imported file that has a module header declares exactly the imported
  name. The error is reported at the import.
- Standard input (`-`), the checker's in-memory default path (`<source>`),
  and language-server documents without a local file path have no file
  name and are not compared. The playground's documents have no file
  reader, so they keep the in-memory path. Files without a module header
  take their name from the file and need no comparison.

Only the suffix of the path is compared. Agda derives the project root by
removing the module's components from the path, so a matching suffix is
exactly the condition under which that root exists.

## Evidence

Owned fixtures under `.x/fixtures/owned/rejected/names/` cover a misnamed
file, a nested module name in a flat file, and an import of a misnamed
file. `./x oracle` confirms the upstream error for each. Two tests had
used mismatched names (`Words` checked as `Demo.agda` and `M` as
`exact.agda`) and now use matching paths. The pinned conformance shards
are unchanged.
