const uri = "file:///Example.agda";
let receive;
let opened = false;

function rpc(method, params, id) {
  return JSON.parse(receive(JSON.stringify({ jsonrpc: "2.0", id, method, params })));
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
      self.postMessage({ ready: true });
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
    const publication = messages.find(({ method, params }) =>
      method === "textDocument/publishDiagnostics"
      && params.uri === uri
      && params.version === version
    );
    if (!publication) {
      const failure = messages.find(({ method }) => method === "window/logMessage");
      throw new Error(failure?.params.message ?? "agx did not check this revision");
    }
    opened = true;
    self.postMessage({ version, diagnostics: publication.params.diagnostics });
  } catch (error) {
    opened = false;
    // A rejected newer LSP revision must be closed before the next open.
    try {
      rpc("textDocument/didClose", { textDocument: { uri } });
      self.postMessage({ version, failure: error.message });
    } catch (closeError) {
      self.postMessage({ failure: closeError.message });
    }
  }
});

self.addEventListener("unhandledrejection", ({ reason }) => {
  self.postMessage({ failure: reason?.message ?? String(reason) });
});

importScripts("./agx_worker.bc.wasm.js");
