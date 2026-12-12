export type Diagnostic = {
  message: string;
  severity: number;
  range: {
    start: { line: number; character: number };
    end: { line: number; character: number };
  };
};

export type DocumentSymbol = {
  name: string;
  kind: number;
  location: { uri: string; range: Diagnostic["range"] };
};

export type CheckState =
  | { kind: "checking" }
  | { kind: "checked"; diagnostics: readonly Diagnostic[]; symbols: readonly DocumentSymbol[] }
  | { kind: "failed"; message: string };

type WorkerReply =
  | { kind: "ready" }
  | { kind: "checked"; version: number; diagnostics: Diagnostic[]; symbols: DocumentSymbol[] }
  | { kind: "rejected"; version: number; message: string }
  | { kind: "unavailable"; message: string };

type Document = {
  getVersionId(): number;
  getValue(): string;
};

export function connectChecker(
  worker: Worker,
  source: Document,
  render: (state: CheckState) => void,
) {
  let phase: "loading" | "ready" | "unavailable" = "loading";
  let timer: number | undefined;
  let inFlight: number | undefined;
  let lastSent: number | undefined;

  function checkLatest() {
    if (phase !== "ready" || timer !== undefined || inFlight !== undefined) return;
    const version = source.getVersionId();
    if (version === lastSent) return;
    lastSent = version;
    inFlight = version;
    render({ kind: "checking" });
    worker.postMessage({ version, text: source.getValue() });
  }

  function unavailable(message: string) {
    if (phase === "unavailable") return;
    phase = "unavailable";
    inFlight = undefined;
    window.clearTimeout(timer);
    worker.terminate();
    render({ kind: "failed", message: `Checker unavailable. ${message}` });
  }

  worker.addEventListener("message", ({ data }: MessageEvent<WorkerReply>) => {
    if (data.kind === "unavailable") {
      unavailable(data.message);
      return;
    }
    if (data.kind === "ready") {
      if (phase !== "loading") return;
      phase = "ready";
      checkLatest();
      return;
    }
    if (data.version !== inFlight) return;
    inFlight = undefined;
    if (data.version === source.getVersionId()) {
      render(
        data.kind === "checked"
          ? { kind: "checked", diagnostics: data.diagnostics, symbols: data.symbols }
          : { kind: "failed", message: data.message },
      );
    }
    checkLatest();
  });
  worker.addEventListener("error", ({ message }) => unavailable(message));

  return function documentChanged() {
    if (phase !== "ready") return;
    render({ kind: "checking" });
    window.clearTimeout(timer);
    timer = window.setTimeout(() => {
      timer = undefined;
      checkLatest();
    }, 150);
  };
}
