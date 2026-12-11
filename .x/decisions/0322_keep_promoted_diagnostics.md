# Keep promoted compiler diagnostics in failure excerpts

OxCaml can put `Error (warning …)` in the build log when a warning is
fatal. The previous marker list missed that line, so the compact
excerpt could spend its entire budget on the Dune invocation. Recognize
promoted errors and agx's rich diagnostic heading before selecting the
bounded excerpt. Complete subprocess logs remain available.

Native tests place a long invocation or activity line after each kind of
diagnostic. The Agda model proves that any number of activity lines can
precede the first recognized diagnostic within a stream. The existing
budget law bounds the chosen window.
