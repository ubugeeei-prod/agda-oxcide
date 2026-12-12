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

  let compatibility ?(incomplete = 0) ?(working_tree = false) () =
    Json.object_
      [
        ("schema", Json.int 1);
        ("compiler_revision", Json.string "f1027780123456789");
        ("working_tree", Json.bool working_tree);
        ( "summary",
          Json.object_
            [
              ("date", Json.string "2026-12-10");
              ("total", Json.int 2919);
              ("accepted", Json.int 810);
              ("incomplete", Json.int incomplete);
            ] );
      ]
  in

  let csv =
    "workload,pair,order,variant,wall_ns,instructions,cycles,peak_rss_bytes\n\
     properties_32,1,1,after,1000000000,3,4,5\n\
     properties_32,1,2,before,12000000000,3,4,5\n\
     properties_8,1,1,before,90000000000,3,4,5\n\
     properties_32,2,1,before,16000000000,3,4,5\n\
     properties_32,2,2,after,3000000000,3,4,5\n"
  in

  let render ?(verification = verification) ?(compatibility = compatibility ())
      ?(serial = csv) () =
    Dashboard.render ~verification ~compatibility ~serial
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
          "810 / 2,919";
          "20</text>";
          "named behavior tests";
          "pinned modules accepted · f102778";
          "Coverage indicators count modules and cases";
          "refinement: open";
          "32 roots importing Data.Nat.Properties";
          "Median wall time · 2 paired runs";
          "Before · 14.00 s";
          "Shared · 2.00 s";
          "7.0×";
          "</svg>";
        ]);
  it "should ensure that missing measurements fail closed" (fun () ->
      invalid_argument (fun () ->
          ignore (render ~verification:(Json.object_ []) ()));
      invalid_argument (fun () -> ignore (render ~serial:"" ()));
      invalid_argument (fun () ->
          ignore
            (render
               ~serial:(csv ^ "properties_32,3,1,before,14000000000,3,4,5\n")
               ()));
      invalid_argument (fun () ->
          ignore
            (render ~compatibility:(Json.object_ [ ("schema", Json.int 2) ]) ())));
  it "should display incomplete checks separately from accepted modules"
    (fun () ->
      let svg = render ~compatibility:(compatibility ~incomplete:118 ()) () in
      contains svg "810 / 2,919";
      contains svg "118 incomplete");
  it "should reject inconsistent or dirty compatibility snapshots" (fun () ->
      invalid_argument (fun () ->
          ignore
            (render ~compatibility:(compatibility ~incomplete:max_int ()) ()));
      invalid_argument (fun () ->
          ignore
            (render ~compatibility:(compatibility ~working_tree:true ()) ())));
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
