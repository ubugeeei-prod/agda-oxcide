# 0114: compare retained notices with the complete locked Cargo graph

Native verification reads `cargo metadata --locked`, including build-only and
target-specific packages. The owned `Cargo` module checks the six exact direct
Cranelift pins, the crates.io registry boundary, each reviewed license expression,
the inventory row for every resolved package, and the corresponding source grant
in the retained notices. Unicode's additional grant and source NOTICE files are
independent requirements. Unknown license expressions require review.

Normalize CRLF for comparison without rewriting the license wording. Missing
files, empty grants, malformed metadata, duplicate relevant fields, and additional direct
dependencies fail closed. Published Wasmtime crates missing their common LICENSE
use the inspected pinned codegen license only for an explicit package list.

This is a developer check using the owned JSON reader and standard file I/O.
It adds no runtime dependency to agx. Its safe Agda model states the three
independent obligations; executable tests cover the actual metadata and text
checks. Artifact-specific redistribution remains a separate audit.

`./x check` and `./x test` include this check before compiling native code.
The verifier also exposes `licenses` for focused dependency updates. A native
release still needs an inventory of what that particular artifact links.
