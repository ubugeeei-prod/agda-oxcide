let describe, require, equal_int = Test.(describe, require, equal_int)
let equal_string, raises = Test.(equal_string, raises)
let invalid_argument, failf = Test.(invalid_argument, failf)

let () =
  describe "lex" @@ fun it ->
  let scan text = Lex.scan (Source.of_string text) in
  let significant tokens =
    List.init (Lex.count tokens) Fun.id
    |> List.filter (fun index ->
           not (Lex.is_trivia (Lex.token tokens index).#kind))
    |> List.map (fun index -> Lex.text tokens index)
  in
  let preserves_every_byte text =
    let tokens = scan text in
    let position = ref 0 in
    let significant = ref 0 in
    for index = 0 to Lex.count tokens - 1 do
      let token = Lex.token tokens index in
      equal_int ~expected:!position token.#start;
      require (token.#length > 0) "a concrete token made no progress";
      if not (Lex.is_trivia token.#kind) then incr significant;
      require (Lex.kind tokens index = token.#kind) "kind projection changed";
      equal_int ~expected:token.#line (Lex.line tokens index);
      equal_int ~expected:token.#column (Lex.column tokens index);
      require
        (Lex.matches tokens index (Lex.text tokens index))
        "spelling changed";
      require (not (Lex.matches tokens index "")) "an empty concrete token";
      position := !position + token.#length
    done;
    equal_int ~expected:!significant (Lex.significant_count tokens);
    equal_int ~expected:(String.length text) !position;
    let eof = Lex.count tokens in
    let end_ = Lex.token tokens eof in
    require (Lex.kind tokens eof = Lex.End) "kind projection lost EOF";
    equal_int ~expected:end_.#line (Lex.line tokens eof);
    equal_int ~expected:end_.#column (Lex.column tokens eof);
    require (Lex.matches tokens eof "") "EOF should match the empty spelling";
    require (not (Lex.matches tokens eof "x")) "EOF matched a nonempty spelling";
    let store = Tree.create_store ~capacity:0 in
    equal_string ~expected:text (Tree.to_string (Lex.tree store tokens))
  in
  (* The position of the token that follows a prefix. Bulk skipping must give
        the same answer as advancing one scalar at a time. *)
  let after prefix =
    let tokens = scan (prefix ^ "x") in
    let last = Lex.token tokens (Lex.count tokens - 1) in
    equal_int ~expected:(String.length prefix) last.#start;
    (last.#line, last.#column)
  in
  it "should ensure that arbitrary bytes partition and reconstruct exactly"
    (fun () ->
      for byte = 0 to 255 do
        preserves_every_byte (String.make 1 (Char.chr byte))
      done;
      let random = Random.State.make [| 0x616778 |] in
      for _ = 1 to 2000 do
        preserves_every_byte
          (String.init (Random.State.int random 128) (fun _ ->
               Char.chr (Random.State.int random 256)))
      done);
  it "should ensure that names are maximal and keywords require boundaries"
    (fun () ->
      let tokens =
        scan
          "module M where\n\
           x=y : Set\n\
           f→g = λx → x\n\
           _+_ data? :: 0b foo__bar _→_"
      in
      require
        (significant tokens
        = [
            "module";
            "M";
            "where";
            "x=y";
            ":";
            "Set";
            "f→g";
            "=";
            "λx";
            "→";
            "x";
            "_+_";
            "data?";
            "::";
            "0b";
            "foo__bar";
            "_→_";
          ])
        "a keyword inside a name split the token";
      equal_int ~expected:2 (List.length (Lex.diagnostics tokens)));
  it "should read natural magnitudes without changing their spellings"
    (fun () ->
      List.iter
        (fun (spelling, expected) ->
          let tokens = scan spelling in
          equal_int ~expected:1 (Lex.significant_count tokens);
          equal_int ~expected (Lex.natural tokens 0);
          equal_string ~expected:spelling (Lex.text tokens 0))
        [
          ("000", 0);
          ("1_024", 1024);
          ("0b11_01", 13);
          ("0xDE_AD", 57005);
          (Int.to_string max_int, max_int);
          (Printf.sprintf "0x%x" max_int, max_int);
          ("0b" ^ String.make (Sys.int_size - 1) '1', max_int);
          (Int.to_string max_int ^ "0", -1);
          ("0x" ^ String.make 32 'f', -1);
          ("0b1" ^ String.make (Sys.int_size - 1) '0', -1);
        ]);
  it "should reject numerals in mixfix name parts" (fun () ->
      List.iter
        (fun spelling ->
          let tokens = scan spelling in
          require (Lex.kind tokens 0 = Lex.Invalid) "expected an invalid name";
          equal_string ~expected:spelling (Lex.text tokens 0))
        [ "f_12"; "_0xAB_"; "0b1_g"; "1__2" ];
      List.iter
        (fun spelling ->
          let tokens = scan spelling in
          require (Lex.kind tokens 0 = Lex.Name) "expected a name")
        [ "10th"; "0b102"; "0x"; "f_0xAg" ]);
  it "should recognize Unicode instance braces only as whole words" (fun () ->
      let text = "⦃ x ⦄ ⦃x x⦄" in
      preserves_every_byte text;
      let tokens = scan text in
      let token index expected kind =
        require (Lex.kind tokens index = kind) "wrong delimiter kind";
        equal_string ~expected (Lex.text tokens index)
      in
      token 0 "⦃" Lex.Left_instance;
      token 4 "⦄" Lex.Right_instance;
      token 6 "⦃x" Lex.Name;
      token 8 "x⦄" Lex.Name;
      equal_int ~expected:3 (Lex.token tokens 0).#length;
      equal_int ~expected:5 (Lex.column tokens 4));
  it "should ensure that names and spaces mix ASCII with longer scalars"
    (fun () ->
      let tokens = scan "aλb  \t\xc2\xa0 ∀x'" in
      require
        (List.init (Lex.count tokens) (fun index ->
             let token = Lex.token tokens index in
             ( Lex.kind_name token.#kind,
               token.#start,
               token.#length,
               token.#column ))
        = [ ("name", 0, 4, 1); ("whitespace", 4, 6, 4); ("name", 10, 5, 11) ])
        "a name, mixed whitespace, and a name";
      (* A no-break space ends a name; an invalid byte ends it and is kept. *)
      require
        (significant (scan "a\xc2\xa0b") = [ "a"; "b" ])
        "a no-break space";
      let broken = scan "ab\xffcd" in
      equal_int ~expected:3 (Lex.count broken);
      require ((Lex.token broken 1).#kind = Lex.Invalid) "the invalid byte";
      require (Lex.has_errors broken) "the error state");
  it "should ensure that comments, pragmas, and holes retain distinct roles"
    (fun () ->
      let text =
        "{-# OPTIONS --safe #-}\n{- a {- b -} c -} x -- λ\n{! f {!x!} !}"
      in
      let tokens = scan text in
      require (not (Lex.has_errors tokens)) "well-formed nesting was rejected";
      require
        (significant tokens = [ "{-# OPTIONS --safe #-}"; "x"; "{! f {!x!} !}" ])
        "pragma or hole became trivia";
      preserves_every_byte text);
  it "should ensure that quoted text does not start comments" (fun () ->
      let tokens = scan "\"{- not a comment -} \\\"\" '\\n' 'λ'" in
      require (not (Lex.has_errors tokens)) "escaped quote did not close";
      require
        (significant tokens = [ "\"{- not a comment -} \\\"\""; "'\\n'"; "'λ'" ])
        "quoted content changed");
  it
    "should ensure that two dashes begin a comment only at the start of a token"
    (fun () ->
      (* Whatever follows them, as upstream reads it: [-->] and [--x] are
            comments, and [x--y] is one name. *)
      require
        (significant (scan "a --> b\nc") = [ "a"; "c" ])
        "an arrow-like word";
      require
        (significant (scan "a --x\nc") = [ "a"; "c" ])
        "dashes before a name";
      require (significant (scan "a ---- b\nc") = [ "a"; "c" ]) "more dashes";
      require
        (significant (scan "x--y z") = [ "x--y"; "z" ])
        "dashes inside a name";
      require
        (significant (scan "x-- z") = [ "x--"; "z" ])
        "dashes ending a name";
      require
        (significant (scan "a {--} b") = [ "a"; "b" ])
        "an empty block comment");
  it "should ensure that positions handle BOM, CRLF, tabs, and Unicode"
    (fun () ->
      let tokens = scan "\xef\xbb\xbfλ\r\n\tx\n" in
      let x = Lex.token tokens 4 in
      equal_string ~expected:"x" (Lex.text tokens 4);
      equal_int ~expected:2 x.#line;
      equal_int ~expected:9 x.#column;
      let eof = Lex.token tokens (Lex.count tokens) in
      equal_int ~expected:3 eof.#line;
      equal_int ~expected:1 eof.#column;
      equal_int ~expected:0 eof.#length);
  it
    "should ensure that positions after comments count scalars, tabs, and lines"
    (fun () ->
      require (after "{- abc -}" = (1, 10)) "plain bytes";
      (* A scalar of several bytes is one column. *)
      require (after "{- λ→∀ -}" = (1, 10)) "scalars of several bytes";
      (* A tab moves to the next multiple of eight, also inside a comment. *)
      require (after "{-\t-}" = (1, 11)) "a tab in a comment";
      require (after "{- a\tb\t-}" = (1, 19)) "two tabs";
      require (after "{- a\nbc -}" = (2, 6)) "a line feed";
      require (after "{- a\r\nbc -}" = (2, 6)) "a carriage return and line feed";
      require (after "{- a\rbc -}" = (2, 6)) "a lone carriage return";
      (* Bytes that only begin a delimiter are ordinary. *)
      require (after "{- a-b{c}d -}" = (1, 14)) "lone delimiter bytes";
      require (after "{- {- - -} } -}" = (1, 16)) "a nested comment";
      require (after "{! a!b !}" = (1, 10)) "a hole";
      require (after "-- λ\tz\n" = (2, 1)) "a line comment";
      (* A comment that ends the input leaves the end where its last scalar is. *)
      let tokens = scan "-- aλ\tb" in
      let end_ = Lex.token tokens (Lex.count tokens) in
      equal_int ~expected:1 end_.#line;
      equal_int ~expected:10 end_.#column);
  it "should preserve comment positions at every word lane" (fun () ->
      for lane = 0 to 7 do
        let before = String.make (16 + lane) 'a' in
        let tail = String.make 17 'b' ^ "-}" in
        let column = 3 + String.length before in
        for byte = 0 to 127 do
          let comment = "{-" ^ before ^ String.make 1 (Char.chr byte) ^ tail in
          let line, column =
            match byte with
            | 10 | 13 -> (2, 1)
            | 9 -> (1, column + (8 - ((column - 1) land 7)))
            | _ -> (1, column + 1)
          in
          require
            (after comment = (line, column + String.length tail))
            "a byte in a comment word changed the source position"
        done;
        let nested = "{-" ^ before ^ "{-nested-}" ^ tail in
        let tokens = scan (nested ^ "x") in
        equal_int ~expected:2 (Lex.count tokens);
        require (not (Lex.has_errors tokens)) "the nested delimiters were lost";
        let bad = scan ("{-" ^ before ^ "\xff" ^ tail ^ "x") in
        require (Lex.has_errors bad) "malformed UTF-8 in a comment was skipped"
      done);
  it "should ensure that malformed input is retained and diagnosed" (fun () ->
      List.iter
        (fun text ->
          let tokens = scan text in
          require (Lex.has_errors tokens) "malformed input had no error";
          preserves_every_byte text)
        [
          "\xff";
          "-- \xff";
          "{- \xc0\x80 -}";
          "\000";
          "{-";
          "{!";
          "\"";
          "'";
          "foo__bar";
        ];
      let tokens = Lex.scan ~max_diagnostics:0 (Source.of_string "\xff\xfe") in
      require (Lex.has_errors tokens) "a zero diagnostic budget hid failure";
      equal_int ~expected:0 (List.length (Lex.diagnostics tokens));
      equal_int ~expected:2 (Lex.omitted_diagnostics tokens));
  it "should ensure that resource limits fail distinctly" (fun () ->
      let exhausted expected exercise =
        raises ~expected:"lex resource exhaustion"
          ~matches:(function
            | Lex.Resource_exhausted actual -> actual = expected | _ -> false)
          exercise
      in
      exhausted Lex.Source_bytes (fun () ->
          ignore (Lex.scan ~max_bytes:0 (Source.of_string "x")));
      exhausted Lex.Tokens (fun () ->
          ignore (Lex.scan ~max_tokens:0 (Source.of_string "x")));
      exhausted Lex.Nesting (fun () ->
          ignore (Lex.scan ~max_depth:1 (Source.of_string "{- {- -} -}")));
      List.iter
        (fun index ->
          invalid_argument (fun () ->
              let _ = Lex.token (scan "x") index in
              ());
          invalid_argument (fun () -> ignore (Lex.kind (scan "x") index));
          invalid_argument (fun () -> ignore (Lex.line (scan "x") index));
          invalid_argument (fun () -> ignore (Lex.column (scan "x") index));
          invalid_argument (fun () -> ignore (Lex.matches (scan "x") index "")))
        [ -1; 2; max_int ];
      invalid_argument (fun () ->
          ignore (Lex.scan ~max_tokens:(-1) (Source.of_string ""))));
  it "should bound token storage by the input bytes and configured budget"
    (fun () ->
      List.iter
        (fun length ->
          let source = Source.of_string (String.make length '(') in
          let tokens = Lex.scan ~max_tokens:length source in
          equal_int ~expected:length (Lex.count tokens);
          let eof = Lex.token tokens length in
          equal_int ~expected:length eof.#start;
          if length > 0 then
            raises ~expected:"token budget exhausted"
              ~matches:(function
                | Lex.Resource_exhausted Lex.Tokens -> true | _ -> false)
              (fun () -> ignore (Lex.scan ~max_tokens:(length - 1) source)))
        [ 0; 1; 63; 64; 65; 127; 128; 129 ];
      let source = Source.of_string "x" in
      let before = Gc.allocated_bytes () in
      let tokens = Lex.scan source in
      let allocated = Gc.allocated_bytes () -. before in
      equal_int ~expected:1 (Lex.count tokens);
      if allocated > 512. then
        failf "a one-byte source allocated %.0f bytes" allocated);
  it "should ensure that long runs do not allocate per byte" (fun () ->
      List.iter
        (fun bytes ->
          let source = Source.of_string bytes in
          Gc.full_major ();
          let before = Gc.allocated_bytes () in
          let tokens = Lex.scan source in
          let allocated = Gc.allocated_bytes () -. before in
          equal_int ~expected:1 (Lex.count tokens);
          if allocated > 4096. then
            failf "one long token allocated %.0f bytes" allocated)
        [ String.make (1024 * 1024) 'x'; String.make (1024 * 1024) '_' ]);
  it "should ensure that token storage keeps every token as it grows" (fun () ->
      (* Far more tokens than the first block holds, of varying kinds and widths. *)
      let count = 5000 in
      let text =
        String.concat ""
          (List.init count (fun index ->
               if index mod 3 = 0 then "(\n" else Printf.sprintf "x%d " index))
      in
      let tokens = scan text in
      let position = ref 0 and line = ref 1 and column = ref 1 in
      for index = 0 to Lex.count tokens - 1 do
        let token = Lex.token tokens index in
        equal_int ~expected:!position token.#start;
        equal_int ~expected:!line token.#line;
        equal_int ~expected:!column token.#column;
        position := !position + token.#length;
        if token.#kind = Lex.Newline then (
          incr line;
          column := 1)
        else column := !column + token.#length
      done;
      equal_int ~expected:(String.length text) !position;
      equal_int ~expected:(2 * count) (Lex.count tokens);
      require ((Lex.token tokens 0).#kind = Lex.Left_paren) "the first token";
      require
        (Lex.text tokens (Lex.count tokens - 2)
        = Printf.sprintf "x%d" (count - 1))
        "the last name");
  it "should decode quoted values and preserve their source bytes" (fun () ->
      let source =
        {| "é" "a\x1f600\&f" "span\
  \" '\o101' '\^C' '\SOH' '\xD800' |}
      in
      preserves_every_byte source;
      let tokens = scan source in
      require
        (not (Lex.has_errors tokens))
        "the quoted source has lexical errors";
      let literals =
        List.init (Lex.count tokens) Fun.id
        |> List.filter (fun index ->
               not (Lex.is_trivia (Lex.kind tokens index)))
        |> List.map (Lex.literal tokens)
      in
      match literals with
      | [
       Ok (Lex.Text a);
       Ok (Lex.Text b);
       Ok (Lex.Text c);
       Ok (Lex.Scalar d);
       Ok (Lex.Scalar e);
       Ok (Lex.Scalar f);
       Ok (Lex.Scalar g);
      ] ->
          equal_string ~expected:"é" a;
          equal_string ~expected:"a😀f" b;
          equal_string ~expected:"span" c;
          equal_int ~expected:65 d;
          equal_int ~expected:3 e;
          equal_int ~expected:1 f;
          equal_int ~expected:0xd800 g
      | _ -> failf "expected three strings and four characters");
  it "should copy UTF-8 spans between and after escapes" (fun () ->
      let ascii = String.make 37 'a' in
      let input = "\"" ^ ascii ^ "\\n猫" ^ ascii ^ "\\&😀" ^ ascii ^ "\"" in
      let expected = ascii ^ "\n猫" ^ ascii ^ "😀" ^ ascii in
      match Lex.literal (scan input) 0 with
      | Ok (Lex.Text decoded) -> equal_string ~expected decoded
      | _ -> failf "expected a string literal");
  it "should reject malformed quoted values during decoding" (fun () ->
      List.iter
        (fun text ->
          match Lex.literal (scan text) 0 with
          | Error _ -> ()
          | Ok _ -> failf "unexpectedly decoded %S" text)
        [
          {|'ab'|};
          {|'\&'|};
          {|"\q"|};
          {|'\x'|};
          {|'\x110000'|};
          {|"unfinished|};
          "\"\\nvalid-prefix\xff\"";
        ]);
  it "should decode control escapes by name and by caret notation" (fun () ->
      List.iter
        (fun (escape, expected) ->
          let tokens = scan ("'\\" ^ escape ^ "'") in
          Test.assert_eq ~expected:(Ok (Lex.Scalar expected))
            (Lex.literal tokens 0))
        [
          ("a", 7);
          ("b", 8);
          ("t", 9);
          ("v", 11);
          ("f", 12);
          ("r", 13);
          ("SP", 32);
          ("^@", 0);
          ("^_", 31);
        ]);
  it "should distinguish malformed gaps from valid quoted text" (fun () ->
      List.iter
        (fun (text, reason) ->
          match Lex.literal (scan text) 0 with
          | Error actual -> equal_string ~expected:reason actual
          | Ok _ -> failf "unexpectedly decoded %S" text)
        [
          ("\"\\ \"", "unterminated string gap");
          ("\"\\ x\"", "expected whitespace in string gap");
          ("\"\\^ \"", "unrecognized escape");
          ("\"\\^\"", "unrecognized escape");
          ("\"", "unterminated literal");
          ("word", "expected a string or character token");
        ]);
  it "should refuse invalid lexer budgets before examining source" (fun () ->
      let source = Source.of_string "" in
      List.iter invalid_argument
        [
          (fun () -> ignore (Lex.scan ~max_tokens:(-1) source));
          (fun () -> ignore (Lex.scan ~max_depth:(-1) source));
        ];
      raises ~expected:"nesting budget"
        ~matches:(function
          | Lex.Resource_exhausted Nesting -> true | _ -> false)
        (fun () -> ignore (Lex.scan ~max_depth:0 (Source.of_string "{- -}"))));
  it "should identify goal, end, and ASCII quantifier tokens" (fun () ->
      let tokens = scan "? forall" in
      Test.assert_eq ~expected:Lex.Hole (Lex.kind tokens 0);
      Test.assert_eq ~expected:Lex.Forall (Lex.kind tokens 2);
      equal_string ~expected:"hole" (Lex.kind_name (Lex.kind tokens 0));
      equal_string ~expected:"end"
        (Lex.kind_name (Lex.kind tokens (Lex.count tokens))));
  it "should classify every reserved word and leave primed spellings as names"
    (fun () ->
      List.iter
        (fun word ->
          let tokens = scan word in
          require
            (Lex.count tokens = 1 && Lex.kind tokens 0 <> Lex.Name)
            (Printf.sprintf "%S was not reserved: %d tokens, %s" word
               (Lex.count tokens)
               (Lex.kind_name (Lex.kind tokens 0)));
          let primed = scan (word ^ "'") in
          require
            (Lex.count primed = 1 && Lex.kind primed 0 = Lex.Name)
            (Printf.sprintf "%S' was not a name" word))
        [
          "=";
          "|";
          ":";
          "?";
          "\\";
          "->";
          "λ";
          "do";
          "in";
          "→";
          "∀";
          "let";
          "data";
          "open";
          "with";
          "field";
          "infix";
          "macro";
          "quote";
          "using";
          "where";
          "forall";
          "hiding";
          "import";
          "infixl";
          "infixr";
          "module";
          "mutual";
          "opaque";
          "public";
          "record";
          "syntax";
          "tactic";
          "overlap";
          "pattern";
          "private";
          "rewrite";
          "unquote";
          "abstract";
          "instance";
          "renaming";
          "variable";
          "inductive";
          "postulate";
          "primitive";
          "quoteTerm";
          "unfolding";
          "unquoteDef";
          "coinductive";
          "constructor";
          "interleaved";
          "unquoteDecl";
          "eta-equality";
          "no-eta-equality";
        ];
      List.iter
        (fun word ->
          let tokens = scan word in
          require
            (Lex.count tokens = 1 && Lex.kind tokens 0 = Lex.Name)
            (Printf.sprintf "%S was reserved" word))
        [
          "dot";
          "lets";
          "datas";
          "fields";
          "modules";
          "abstracts";
          "eta-equalit";
        ]);
  it "should scan dot runs as single dots despite the reserved dot words"
    (fun () ->
      let kinds text =
        let tokens = scan text in
        List.init (Lex.count tokens) (Lex.kind tokens)
      in
      Test.assert_eq ~expected:[ Lex.Dot; Lex.Dot ] (kinds "..");
      Test.assert_eq ~expected:[ Lex.Dot; Lex.Dot; Lex.Dot ] (kinds "...");
      Test.assert_eq
        ~expected:[ "x"; "."; "."; "y"; "."; "."; "."; "|"; "z" ]
        (significant (scan "x..y ... | z")));
  it "should refuse negative byte and diagnostic budgets" (fun () ->
      let source = Source.of_string "" in
      invalid_argument (fun () -> ignore (Lex.scan ~max_bytes:(-1) source));
      invalid_argument (fun () ->
          ignore (Lex.scan ~max_diagnostics:(-1) source)))
