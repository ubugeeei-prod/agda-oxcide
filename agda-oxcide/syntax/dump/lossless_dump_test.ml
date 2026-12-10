let describe, equal_string, invalid_argument, raises =
  Test.(describe, equal_string, invalid_argument, raises)

let scan text = Lex.scan (Source.of_string text)
let parse text = Parse.parse (scan text)

let () =
  describe "syntax dump" @@ fun it ->
  it "should represent an empty source with an empty root" (fun () ->
      equal_string ~expected:"agx-ir lossless v1\ntree\n  root 0..0\nconcrete\n"
        (Lossless_dump.render (parse "")));
  it
    "should snapshot concrete shape with Unicode, trivia, and a syntax template"
    (fun () ->
      let source =
        "α : Set → Set\r\nα x = (λ y → y) x\t-- comment\r\nsyntax α x = ⟨ x ⟩\n"
      in
      let dump = Lossless_dump.render (parse source) in
      equal_string ~expected:dump (Lossless_dump.render (parse source));
      Snap.check ~file:"syntax.snap" ~path:"agda-oxcide/syntax/dump/syntax.snap"
        dump);
  it "should snapshot original malformed bytes and lexical recovery" (fun () ->
      let tokens = scan "\239\187\191x = \255\000\t\r\n{- unfinished" in
      let dump = Lossless_dump.render_tokens tokens in
      Snap.check ~file:"recovery.snap"
        ~path:"agda-oxcide/syntax/dump/recovery.snap" dump);
  it "should recover each byte from the quoted token leaves" (fun () ->
      let source = String.init 256 Char.chr in
      let dump = Lossless_dump.render_tokens (scan source) in
      let recovered =
        String.split_on_char '\n' dump
        |> List.filter_map (fun row ->
               if String.starts_with ~prefix:"    " row then
                 let first = String.index row '"' + 1 in
                 let length = String.length row - first - 1 in
                 Some (Scanf.unescaped (String.sub row first length))
               else None)
        |> String.concat ""
      in
      equal_string ~expected:source recovered);
  it "should refuse an output limit one byte below a complete dump" (fun () ->
      let syntax = parse "x = \"a\\\\b\"\n" in
      let dump = Lossless_dump.render syntax in
      let size = String.length dump in
      equal_string ~expected:dump (Lossless_dump.render ~max_bytes:size syntax);
      raises ~expected:"output byte budget"
        ~matches:(function
          | Lossless_dump.Resource_exhausted Output_bytes -> true | _ -> false)
        (fun () -> ignore (Lossless_dump.render ~max_bytes:(size - 1) syntax));
      invalid_argument (fun () ->
          ignore (Lossless_dump.render ~max_bytes:(-1) syntax)));
  it "should apply the nesting budget to concrete expressions" (fun () ->
      let syntax = parse "x = (((x)))" in
      raises ~expected:"nesting budget"
        ~matches:(function
          | Lossless_dump.Resource_exhausted Nesting -> true | _ -> false)
        (fun () -> ignore (Lossless_dump.render ~max_depth:4 syntax)));
  it "should keep omitted lexical diagnostics visible" (fun () ->
      let tokens = Lex.scan ~max_diagnostics:0 (Source.of_string "\255") in
      equal_string
        ~expected:
          ("agx-ir lossless v1\ntree\n  root 0..1\n"
         ^ "    error/invalid 0..1 \"\\xff\"\n"
         ^ "lexical omitted 1\nconcrete unavailable\n")
        (Lossless_dump.render_tokens tokens))
