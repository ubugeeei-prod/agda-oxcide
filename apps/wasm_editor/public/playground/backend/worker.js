const uri = "file:///Example.agda";
let receive;
let opened = false;

function rpc(method, params, id) {
  return JSON.parse(receive(JSON.stringify({ jsonrpc: "2.0", id, method, params })));
}

function documentSymbols() {
  try {
    const [reply] = rpc("textDocument/documentSymbol", { textDocument: { uri } }, 2);
    return Array.isArray(reply?.result) ? reply.result : [];
  } catch {
    return [];
  }
}

Object.defineProperty(self, "agxReceive", {
  set(handler) {
    receive = handler;
    queueMicrotask(() => {
      const [reply] = rpc("initialize", { capabilities: {} }, 1);
      if (reply?.result?.capabilities?.positionEncoding !== "utf-16") {
        throw new Error(reply?.error?.message ?? "Could not initialize agx");
      }
      rpc("initialized", {});
      self.postMessage({ kind: "ready" });
    });
  },
});

self.addEventListener("message", ({ data: { version, text } }) => {
  const textDocument = { uri, version };
  try {
    const messages = opened
      ? rpc("textDocument/didChange", { textDocument, contentChanges: [{ text }] })
      : rpc("textDocument/didOpen", {
          textDocument: { ...textDocument, languageId: "agda", text },
        });
    const publication = messages.find(
      ({ method, params }) =>
        method === "textDocument/publishDiagnostics" &&
        params.uri === uri &&
        params.version === version,
    );
    if (!publication) {
      const failure = messages.find(({ method }) => method === "window/logMessage");
      throw new Error(failure?.params.message ?? "agx did not check this revision");
    }
    opened = true;
    self.postMessage({
      kind: "checked",
      version,
      diagnostics: publication.params.diagnostics,
      symbols: documentSymbols(),
    });
  } catch (error) {
    opened = false;
    // A rejected newer LSP revision must be closed before the next open.
    try {
      rpc("textDocument/didClose", { textDocument: { uri } });
      self.postMessage({ kind: "rejected", version, message: error.message });
    } catch (closeError) {
      self.postMessage({ kind: "unavailable", message: closeError.message });
    }
  }
});

self.addEventListener("unhandledrejection", ({ reason }) => {
  self.postMessage({ kind: "unavailable", message: reason?.message ?? String(reason) });
});

importScripts("./agx_worker.bc.wasm.js");
