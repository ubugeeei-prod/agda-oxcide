import * as monaco from "monaco-editor/editor/editor.api.js";
import type { DocumentSymbol } from "./checker";

// The parser's outline provides declared names and exact UTF-16 ranges.
// These providers look up declarations by name within the current document.
export function connectDocumentNavigation(model: monaco.editor.ITextModel) {
  const names = new Map<string, DocumentSymbol | null>();
  const operators = new Map<string, DocumentSymbol | null>();
  let version = -1;

  function update(symbols: readonly DocumentSymbol[]) {
    names.clear();
    operators.clear();
    version = model.getVersionId();
    for (const symbol of symbols) {
      if (symbol.location.uri !== model.uri.toString()) continue;
      const { name } = symbol;
      names.set(name, names.has(name) ? null : symbol);
      // An operator with one fixed part is written without its holes at a
      // use site, for example [_++_] as [++] and [_∎] as [∎].
      const part = name.replace(/^_|_$/g, "");
      if (part !== name && part !== "" && !part.includes("_")) {
        operators.set(part, operators.has(part) ? null : symbol);
      }
    }
  }

  function declarationAt(position: monaco.Position) {
    if (model.getVersionId() !== version) return;
    const word = model.getWordAtPosition(position);
    if (!word) return;
    const line = model.getLineContent(position.lineNumber);
    if (line[word.startColumn - 2] === "." || line[word.endColumn - 1] === ".") return;
    // A bare name and an operator part can share a spelling in the outline.
    // Leave it unresolved when the outline cannot tell which one was meant.
    if (names.has(word.word) && operators.has(word.word)) return;
    const symbol = names.get(word.word) ?? operators.get(word.word);
    if (symbol) return { symbol, word };
  }

  function definitionAt(position: monaco.Position) {
    const declaration = declarationAt(position);
    if (declaration) return rangeOf(declaration.symbol);
  }

  monaco.languages.registerDefinitionProvider("agda", {
    provideDefinition(document, position) {
      const range = document === model && definitionAt(position);
      if (range) return { uri: model.uri, range };
    },
  });

  monaco.languages.registerHoverProvider("agda", {
    provideHover(document, position) {
      const declaration = document === model && declarationAt(position);
      if (!declaration) return;
      const { symbol, word } = declaration;
      const source = model.getLineContent(symbol.location.range.start.line + 1).trim();
      return {
        range: new monaco.Range(
          position.lineNumber,
          word.startColumn,
          position.lineNumber,
          word.endColumn,
        ),
        contents: [
          { value: "Declaration in this document" },
          { value: `\`\`\`agda\n${source.slice(0, 512)}\n\`\`\`` },
        ],
      };
    },
  });

  monaco.languages.registerCompletionItemProvider("agda", {
    provideCompletionItems(document, position) {
      const suggestions: monaco.languages.CompletionItem[] = [];
      if (document !== model) return { suggestions };
      const word = model.getWordUntilPosition(position);
      const line = model.getLineContent(position.lineNumber);
      if (line[word.startColumn - 2] === ".") return { suggestions };
      const range = new monaco.Range(
        position.lineNumber,
        word.startColumn,
        position.lineNumber,
        model.getWordAtPosition(position)?.endColumn ?? word.endColumn,
      );
      for (const [name, symbol] of names) {
        if (!symbol || !name.startsWith(word.word)) continue;
        suggestions.push({
          label: name,
          insertText: name,
          kind: completionKind(symbol.kind),
          detail: "Document declaration",
          range,
        });
        if (suggestions.length === 64) break;
      }
      return { suggestions };
    },
  });

  return { update, definitionAt };
}

function rangeOf({
  location: {
    range: { start, end },
  },
}: DocumentSymbol) {
  return new monaco.Range(start.line + 1, start.character + 1, end.line + 1, end.character + 1);
}

function completionKind(kind: number) {
  const kinds = monaco.languages.CompletionItemKind;
  switch (kind) {
    case 2:
      return kinds.Module;
    case 8:
      return kinds.Field;
    case 9:
      return kinds.Constructor;
    case 10:
      return kinds.Class;
    default:
      return kinds.Function;
  }
}
