let describe, require = Test.(describe, require)
let invalid_argument = Test.invalid_argument

let () =
  describe "dashboard" @@ fun it ->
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
  in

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
  in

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
  in

  let render ?(verification = verification) ?(compatibility = compatibility)
      ?(before = csv) () =
    Dashboard.render ~verification ~compatibility ~before ~after:csv
  in

  let contains text part =
    let rec go i =
      i + String.length part <= String.length text
      && (String.sub text i (String.length part) = part || go (i + 1))
    in
    require (go 0) part
  in
  it "should ensure that metrics retain their scope and missing measurements"
    (fun () ->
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
        ]);
  it "should ensure that missing measurements fail closed" (fun () ->
      invalid_argument (fun () ->
          ignore (render ~verification:(Json.object_ []) ()));
      invalid_argument (fun () -> ignore (render ~before:"" ()));
      invalid_argument (fun () ->
          ignore
            (render ~compatibility:(Json.object_ [ ("schema", Json.int 2) ]) ())));
  it "should ensure that SVG metadata is escaped" (fun () ->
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
      contains (render ~verification ()) "&lt;script&gt;&amp;&quot;")
