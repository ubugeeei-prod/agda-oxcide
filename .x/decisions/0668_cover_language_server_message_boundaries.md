# Cover language-server message boundaries

Exercise framing with a bare leading line feed and with an extension
parameter beside a supported charset. At the JSON-RPC boundary, reject a
reply in place of a request and reject a non-string method.

The language server tests cover null identifiers, the lower signed 32-bit
boundary, and notifications for request-only methods. A separate test
checks that malformed watcher registration responses leave registration
pending, and that a valid response consumes it only once.
