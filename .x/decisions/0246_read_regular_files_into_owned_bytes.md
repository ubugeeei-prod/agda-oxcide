# 0246 Read regular files into owned bytes

Read the size of the opened file descriptor. When the regular file size
fits the source limit, allocate one buffer and fill it through an OxCaml
`borrow_`. Publish it as immutable source with a checked zero-allocation
conversion. If the file shrinks during the read, publish just the bytes
received. If it grows, continue through the bounded stream reader or
report the limit. Streams grow from bounded chunks until EOF.

The borrowed read calls the bundled
[OxCaml channel operation](https://github.com/oxcaml/oxcaml/blob/5bf53c6e462638bc8af9268479ab5b6b47ae556b/runtime/io.c#L939-L976).
The slice is bounded by the buffer allocated for that read. The runtime
only writes the requested slice during the call, while the owner keeps
the buffer until publication.

Process tests check files and standard input just below, at, and above
64 KiB, with the exact byte limit and a limit one byte smaller.

[Corpus and timing results](../bench/history/2026_12_11_exact_file_input/README.md)
