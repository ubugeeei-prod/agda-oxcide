let describe, require, equal_string = Test.(describe, require, equal_string)
let raises, invalid_argument, fail = Test.(raises, invalid_argument, fail)

let () =
  describe "diag" @@ fun it ->
  let contains text needle =
    let rec go i =
      i + String.length needle <= String.length text
      && (String.sub text i (String.length needle) = needle || go (i + 1))
    in
    require (go 0) (Printf.sprintf "missing %S in %S" needle text)
  in

  let example () =
    let source = Source.of_string "-- λ\nvalue = Set\n" in
    let span =
      Diag.span ~source ~path:"sample.agda" ~start:14 ~length:3 ~line:2
        ~column:9 ()
    in
    {
      Diag.severity = Error;
      code = "typing";
      message = "Set₁ !=< Set";
      primary = { span; message = "this value has the larger universe" };
      related = [];
      notes = [ "A universe does not inhabit itself." ];
      fixes =
        [
          {
            span;
            replacement = "Set₁";
            message = "raise the declared universe";
          };
        ];
    }
  in
  it "should include source, notes, and fixes in rich reports" (fun () ->
      let report = Diag.render Rich (example ()) in
      contains report "error · typing: Set₁ !=< Set";
      contains report "sample.agda:2:9";
      contains report "value = ⟦Set⟧";
      contains report "note: A universe";
      contains report "help: raise";
      require
        (not (String.contains report '\027'))
        "plain rendering emitted ANSI";
      Snap.check ~file:".snap/rich.snap" ~path:"lib/diag/.snap/rich.snap" report);
  it "should distinguish an empty replacement from a space" (fun () ->
      let diagnosis = example () in
      let fix = List.hd diagnosis.fixes in
      let diagnosis =
        { diagnosis with fixes = [ { fix with replacement = "" } ] }
      in
      contains (Diag.render Rich diagnosis) "     remove sample.agda:2:9\n";
      let diagnosis =
        { diagnosis with fixes = [ { fix with replacement = " " } ] }
      in
      contains
        (Diag.render Rich diagnosis)
        "     replace sample.agda:2:9 with  \n");
  it "should render compact reports on one line" (fun () ->
      equal_string ~expected:"sample.agda:2:9: typing: Set₁ !=< Set\n"
        (Diag.render Compact (example ())));
  it "should preserve byte ranges and complete fixes in JSON" (fun () ->
      let report = Json.parse (Diag.render Json (example ())) in
      require (Json.member report "schema" = Some (Json.int 1)) "wrong schema";
      match Json.member report "fixes" with
      | Some (Json.Array [ fix ]) ->
          require
            (Json.member fix "replacement" = Some (Json.string "Set₁"))
            "the fix was changed"
      | _ -> fail "missing fix");
  it "should escape terminal controls and bidi overrides" (fun () ->
      let d = example () in
      let report =
        Diag.render Compact { d with message = "a\027[31m\nb\226\128\174c\255" }
      in
      contains report "\\u{1B}";
      contains report "\\u{A}";
      contains report "\\u{202E}";
      contains report "\\xFF";
      require (not (String.contains report '\027')) "a terminal escape survived");
  it "should check ranges and output budgets" (fun () ->
      invalid_argument (fun () ->
          ignore
            (Diag.span ~source:(Source.of_string "x") ~path:"x" ~start:1
               ~length:1 ~line:1 ~column:1 ()));
      invalid_argument (fun () ->
          ignore
            (Diag.span ~path:"x" ~start:(-1) ~length:0 ~line:1 ~column:1 ()));
      List.iter
        (fun mode ->
          raises ~expected:"diagnostic budget"
            ~matches:(function Diag.Resource_exhausted -> true | _ -> false)
            (fun () -> ignore (Diag.render ~max_bytes:8 mode (example ()))))
        [ Rich; Compact; Json ]);
  it "should bound excerpts at EOF and on long lines" (fun () ->
      let source = Source.of_string (String.make 100_000 'x') in
      let span =
        Diag.span ~source ~path:"long.agda" ~start:100_000 ~length:0 ~line:1
          ~column:100_001 ()
      in
      let d = example () in
      let report =
        Diag.render Rich
          {
            d with
            primary = { span; message = "expected an expression" };
            fixes = [];
          }
      in
      contains report "⟦∅⟧";
      require
        (String.length report < 2048)
        "a source excerpt copied an entire long line");
  it "should keep ANSI opt-in and human-facing" (fun () ->
      contains (Diag.render ~color:true Rich (example ())) "\027[";
      List.iter
        (fun mode ->
          require
            (not
               (String.contains
                  (Diag.render ~color:true mode (example ()))
                  '\027'))
            "ANSI reached machine output")
        [ Compact; Json ]);
  it "should encode non-UTF-8 metadata as explicit bytes" (fun () ->
      let d = example () in
      let json = Json.parse (Diag.render Json { d with message = "\255" }) in
      match Json.member json "message" with
      | Some encoded ->
          require
            (Json.member encoded "encoding" = Some (Json.string "bytes"))
            "invalid UTF-8 was silently rewritten";
          require
            (Json.member encoded "hex" = Some (Json.string "ff"))
            "raw metadata bytes changed"
      | None -> fail "missing encoded message");
  it "should write every byte as the two hex digits it decodes from" (fun () ->
      (* Conformance with `decode-encode` and `encode-digits` in diag.agda:
         byte i becomes digits i lsr 4 and i land 15, and reading the digits
         back as 16 * high + low returns every byte. *)
      let message = String.init 256 Char.chr ^ "\255" in
      let json = Json.parse (Diag.render Json { (example ()) with message }) in
      match
        Option.bind (Json.member json "message") (fun encoded ->
            Json.member encoded "hex")
      with
      | Some (Json.String hex) ->
          let digit index =
            match hex.[index] with
            | '0' .. '9' as c -> Char.code c - 48
            | 'a' .. 'f' as c -> Char.code c - 87
            | c -> fail (Printf.sprintf "not a lowercase hex digit: %C" c)
          in
          equal_string ~expected:message
            (String.init
               (String.length hex / 2)
               (fun index ->
                 Char.chr ((16 * digit (2 * index)) + digit ((2 * index) + 1))));
          require
            (String.length hex = 2 * String.length message)
            "the hex text has an odd length"
      | _ -> fail "missing hex message");
  it "should bound multiline excerpts and retain informational severity"
    (fun () ->
      let bytes = "prefix " ^ String.make 300 'x' ^ "\r\nlast\n" in
      let source = Source.of_string bytes in
      let span =
        Diag.span ~source ~path:"multiple.agda" ~start:7 ~length:305 ~line:1
          ~column:8 ()
      in
      let report =
        Diag.render Rich
          {
            (example ()) with
            severity = Information;
            primary = { span; message = "span" };
            notes = [];
            fixes = [];
          }
      in
      contains report "info · typing:";
      contains report "prefix ⟦";
      contains report "(span continues)";
      require (not (String.contains report '\r')) "excerpt retained CR";
      require (String.length report < 512) "excerpt exceeded its visual bound");
  it "should clip diagnostic fields at scalar boundaries" (fun () ->
      let beginning = String.make 4095 'x' in
      let diagnosis =
        { (example ()) with message = beginning ^ "猫 discarded" }
      in
      equal_string
        ~expected:("sample.agda:2:9: typing: " ^ beginning ^ "…\n")
        (Diag.render Compact diagnosis);
      let report =
        Diag.render Compact { diagnosis with message = "x\u{0080}y" }
      in
      contains report "x\\u{80}y");
  it "should reject invalid coordinates and extreme render budgets" (fun () ->
      List.iter
        (fun (length, line, column) ->
          invalid_argument (fun () ->
              ignore (Diag.span ~path:"x" ~start:0 ~length ~line ~column ())))
        [ (-1, 1, 1); (0, 0, 1); (0, 1, 0) ];
      invalid_argument (fun () ->
          ignore
            (Diag.span ~source:(Source.of_string "x") ~path:"x" ~start:2
               ~length:0 ~line:1 ~column:3 ()));
      List.iter
        (fun max_bytes ->
          invalid_argument (fun () ->
              ignore (Diag.render ~max_bytes Rich (example ()))))
        [ -1; 1_048_577 ];
      raises ~expected:"no diagnostic budget"
        ~matches:(function Diag.Resource_exhausted -> true | _ -> false)
        (fun () -> ignore (Diag.render ~max_bytes:0 Compact (example ()))))
