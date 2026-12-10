open Test_support

let verification =
  Json.object_
    [
      ("schema", Json.int 1);
      ("date", Json.string "2026-12-10");
      ("modules", Json.int 4);
      ("specifications", Json.int 4);
      ("tested_modules", Json.int 4);
      ("native_cases", Json.int 20);
    ]

let compatibility =
  Json.object_
    [
      ("schema", Json.int 1);
      ( "summary",
        Json.object_
          [
            ("date", Json.string "2026-12-10");
            ("total", Json.int 100);
            ("accepted", Json.int 10);
          ] );
    ]

let csv =
  "workload,sample,iterations,wall_ns,cpu_ns,allocated_bytes,bytes_per_op,checksum\n"
  ^ String.concat ""
      (List.map
         (fun name -> name ^ ",1,1,100,100,100,100,1\n")
         [
           "agda_solve_8";
           "agda_solve_32";
           "agda_solve_128";
           "agda_solve_512";
           "agda_implicit_32";
           "agda_check";
         ])

let render ?(verification = verification) ?(compatibility = compatibility)
    ?(before = csv) () =
  Dashboard.render ~verification ~compatibility ~before ~after:csv

let contains text part =
  let rec go i =
    i + String.length part <= String.length text
    && (String.sub text i (String.length part) = part || go (i + 1))
  in
  require (go 0) part

let svg_keeps_metrics_and_their_limits_visible () =
  let svg = render () in
  List.iter (contains svg)
    [
      "<svg ";
      "4 / 4";
      "10 / 100";
      "20</text>";
      "named behavior tests";
      "compatibility modules accepted";
      "Line/branch coverage: not measured";
      "refinement: open";
      "1.0×";
      "</svg>";
    ]

let unmeasured_data_is_never_invented () =
  invalid_argument (fun () ->
      ignore (render ~verification:(Json.object_ []) ()));
  invalid_argument (fun () -> ignore (render ~before:"" ()));
  invalid_argument (fun () ->
      ignore
        (render ~compatibility:(Json.object_ [ ("schema", Json.int 2) ]) ()))

let metadata_is_escaped_before_svg_rendering () =
  let verification =
    Json.object_
      [
        ("schema", Json.int 1);
        ("date", Json.string "<script>&\"");
        ("modules", Json.int 4);
        ("specifications", Json.int 4);
        ("tested_modules", Json.int 4);
        ("native_cases", Json.int 20);
      ]
  in
  contains (render ~verification ()) "&lt;script&gt;&amp;&quot;"

let () =
  describe "dashboard"
    [
      it
        "should ensure that metrics retain their scope and missing measurements"
        svg_keeps_metrics_and_their_limits_visible;
      it "should ensure that missing measurements fail closed"
        unmeasured_data_is_never_invented;
      it "should ensure that SVG metadata is escaped"
        metadata_is_escaped_before_svg_rendering;
    ]
