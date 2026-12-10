open Test_support

let contains text needle =
  let rec go i =
    i + String.length needle <= String.length text
    && (String.sub text i (String.length needle) = needle || go (i + 1))
  in
  require (go 0) (Printf.sprintf "missing %S in %S" needle text)

let example () =
  let source = Source.of_string "-- λ\nvalue = Set\n" in
  let span =
    Diag.span ~source ~path:"sample.agda" ~start:14 ~length:3 ~line:2 ~column:9
      ()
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
        { span; replacement = "Set₁"; message = "raise the declared universe" };
      ];
  }

let rich_reports_include_source_notes_and_fixes () =
  let report = Diag.render Rich (example ()) in
  contains report "error · typing: Set₁ !=< Set";
  contains report "sample.agda:2:9";
  contains report "value = ⟦Set⟧";
  contains report "note: A universe";
  contains report "help: raise";
  require (not (String.contains report '\027')) "plain rendering emitted ANSI"

let compact_reports_are_single_lines_without_context () =
  equal_string ~expected:"sample.agda:2:9: typing: Set₁ !=< Set\n"
    (Diag.render Compact (example ()))

let json_keeps_ranges_and_edits_in_the_same_model () =
  let report = Json.parse (Diag.render Json (example ())) in
  require (Json.member report "schema" = Some (Json.int 1)) "wrong schema";
  match Json.member report "fixes" with
  | Some (Json.Array [ fix ]) ->
      require
        (Json.member fix "replacement" = Some (Json.string "Set₁"))
        "the fix was changed"
  | _ -> fail "missing fix"

let control_bytes_and_bidi_overrides_cannot_escape () =
  let d = example () in
  let report =
    Diag.render Compact { d with message = "a\027[31m\nb\226\128\174c\255" }
  in
  contains report "\\u{1B}";
  contains report "\\u{A}";
  contains report "\\u{202E}";
  contains report "\\xFF";
  require (not (String.contains report '\027')) "a terminal escape survived"

let locations_and_output_limits_are_checked () =
  invalid_argument (fun () ->
      ignore
        (Diag.span ~source:(Source.of_string "x") ~path:"x" ~start:1 ~length:1
           ~line:1 ~column:1 ()));
  invalid_argument (fun () ->
      ignore (Diag.span ~path:"x" ~start:(-1) ~length:0 ~line:1 ~column:1 ()));
  List.iter
    (fun mode ->
      raises ~expected:"diagnostic budget"
        ~matches:(function Diag.Resource_exhausted -> true | _ -> false)
        (fun () -> ignore (Diag.render ~max_bytes:8 mode (example ()))))
    [ Rich; Compact; Json ]

let eof_and_long_lines_have_bounded_excerpts () =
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
    "a source excerpt copied an entire long line"

let ansi_is_opt_in_and_does_not_reach_compact_or_json () =
  contains (Diag.render ~color:true Rich (example ())) "\027[";
  List.iter
    (fun mode ->
      require
        (not
           (String.contains (Diag.render ~color:true mode (example ())) '\027'))
        "ANSI reached machine output")
    [ Compact; Json ]

let non_utf8_metadata_is_encoded_as_explicit_bytes_in_json () =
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
  | None -> fail "missing encoded message"

let () =
  describe "diag"
    [
      it "should ensure that rich reports include source, notes, and fixes"
        rich_reports_include_source_notes_and_fixes;
      it "should ensure that compact reports have one line"
        compact_reports_are_single_lines_without_context;
      it "should ensure that JSON preserves byte ranges and complete fixes"
        json_keeps_ranges_and_edits_in_the_same_model;
      it "should ensure that terminal controls and bidi overrides are escaped"
        control_bytes_and_bidi_overrides_cannot_escape;
      it "should ensure that ranges and output budgets are checked"
        locations_and_output_limits_are_checked;
      it "should ensure that EOF and long lines have bounded excerpts"
        eof_and_long_lines_have_bounded_excerpts;
      it "should ensure that ANSI stays opt-in and human-facing"
        ansi_is_opt_in_and_does_not_reach_compact_or_json;
      it "should ensure that non-UTF8 metadata has an explicit byte encoding"
        non_utf8_metadata_is_encoded_as_explicit_bytes_in_json;
    ]
