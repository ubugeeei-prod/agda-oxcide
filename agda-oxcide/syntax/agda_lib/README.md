# Library files

Parse Agda's `.agda-lib` files into typed values and find the library file
that owns a module, with the rules of pinned Agda 2.8.0. The operations take
file contents and directory listings as values; the executable root reads the
file system. [Decision 0526](../../../.x/decisions/0526_library_files.md)
describes how the checker applies a library's `flags` and `include`
directories.
