# Verify phone editing through WebKit

Run the existing desktop and Pixel 7 tests in Chromium. Add an iPhone 15
device profile backed by Playwright’s WebKit build to the Pages gate. The
WebKit test waits for the Wasm diagnostic and exercises the touch controls
for diagnostic jumps, operator declarations, and inserting a symbol.
The engine and viewport are emulated.

The self-hosting test compares request hosts with the page’s actual host.
The same assertion now works in local preview and on the published site.
