# Name the CLI I/O boundary at its call sites

The argument dispatcher qualifies effects through `Cli_io`. Parallel file
checks still take the portable reader directly, and the executable still
interprets input requests and owns the process resources. Qualifying the
calls makes the distinction visible where requests are read and where
results are published.

The CLI suite, formatting check, and production I/O audit verify the same
command paths and ownership rules after removing the broad module opens.
