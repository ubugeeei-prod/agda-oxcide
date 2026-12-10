let field value name =
  match Json.member value name with
  | Some value -> value
  | None -> invalid_arg ("Dashboard: missing " ^ name)

let integer value name =
  match Json.integer (field value name) with
  | Some n when n >= 0 -> n
  | _ -> invalid_arg ("Dashboard: invalid " ^ name)

let string value name =
  match field value name with
  | Json.String text -> text
  | _ -> invalid_arg ("Dashboard: invalid " ^ name)

let escape text =
  let buffer = Buffer.create (String.length text) in
  String.iter
    (function
      | '&' -> Buffer.add_string buffer "&amp;"
      | '<' -> Buffer.add_string buffer "&lt;"
      | '>' -> Buffer.add_string buffer "&gt;"
      | '"' -> Buffer.add_string buffer "&quot;"
      | '\'' -> Buffer.add_string buffer "&apos;"
      | byte -> Buffer.add_char buffer byte)
    text;
  Buffer.contents buffer

let samples text =
  let table = Hashtbl.create 16 in
  match String.split_on_char '\n' text with
  | header :: rows
    when String.starts_with ~prefix:"workload,sample,iterations," header ->
      List.iter
        (fun line ->
          if line <> "" then (
            let fields = String.split_on_char ',' line |> Array.of_list in
            if Array.length fields < 8 then
              invalid_arg "Dashboard: malformed sample";
            let iterations = int_of_string fields.(2) in
            let wall = Int64.of_string fields.(3) in
            if iterations <= 0 || wall <= 0L then
              invalid_arg "Dashboard: invalid measurement";
            let ns = Int64.to_float wall /. float iterations in
            let bytes = float_of_string fields.(6) in
            if
              ns <= 0. || bytes < 0.
              || not (Float.is_finite ns && Float.is_finite bytes)
            then invalid_arg "Dashboard: invalid measurement";
            let old =
              Option.value ~default:[] (Hashtbl.find_opt table fields.(0))
            in
            Hashtbl.replace table fields.(0) ((ns, bytes) :: old)))
        rows;
      table
  | _ -> invalid_arg "Dashboard: missing sample header"

let median values =
  match List.sort Float.compare values with
  | [] -> invalid_arg "Dashboard: no samples"
  | values -> List.nth values (List.length values / 2)

let measurement table name =
  match Hashtbl.find_opt table name with
  | None -> invalid_arg ("Dashboard: missing workload " ^ name)
  | Some values -> (median (List.map fst values), median (List.map snd values))

let time ns =
  if ns < 1000. then Printf.sprintf "%.0f ns" ns
  else if ns < 1_000_000. then Printf.sprintf "%.2f µs" (ns /. 1000.)
  else Printf.sprintf "%.2f ms" (ns /. 1_000_000.)

let render ~verification ~compatibility ~before ~after =
  if integer verification "schema" <> 1 || integer compatibility "schema" <> 1
  then invalid_arg "Dashboard: unsupported schema";
  let modules = integer verification "modules" in
  let specs = integer verification "specifications" in
  let tests = integer verification "tested_modules" in
  if modules = 0 || specs > modules || tests > modules then
    invalid_arg "Dashboard: inconsistent module coverage";
  let cases = integer verification "native_cases" in
  let summary = field compatibility "summary" in
  let total = integer summary "total"
  and accepted = integer summary "accepted" in
  if total = 0 || accepted > total then
    invalid_arg "Dashboard: inconsistent compatibility coverage";
  let baseline = samples before and optimized = samples after in
  let buffer = Buffer.create 16384 in
  let add format = Printf.bprintf buffer format in
  let text x y size content =
    add "<text x=\"%d\" y=\"%d\" font-size=\"%d\">%s</text>\n" x y size
      (escape content)
  in
  add
    "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"960\" height=\"762\" \
     viewBox=\"0 0 960 762\" role=\"img\" aria-labelledby=\"title \
     description\">\n";
  add
    "<title id=\"title\">agx verification, compatibility, and \
     performance</title>\n";
  add
    "<desc id=\"description\">Source specification and test colocation, pinned \
     standard library acceptance, and measured full-context solver \
     performance. Line and branch coverage are not measured. Native refinement \
     remains open.</desc>\n";
  add
    "<style>svg{background:#fff;color:#172033;font-family:ui-sans-serif,system-ui,sans-serif}text{fill:currentColor}.card{fill:#f5f7fb;stroke:#d8deea}.track{fill:#dce3ef}.before{fill:#8493ad}.after{fill:#2563eb}.muted{fill:#58677c}@media(prefers-color-scheme:dark){svg{background:#0d1117;color:#e6edf3}.card{fill:#161d29;stroke:#303c50}.track{fill:#303c50}.muted{fill:#a5b4ca}.after{fill:#6fa4ff}}</style>\n";
  text 28 39 26 "agx · measured progress";
  text 28 65 13 ("Last verified source snapshot · " ^ string verification "date");
  List.iter
    (fun x ->
      add
        "<rect class=\"card\" x=\"%d\" y=\"86\" width=\"292\" height=\"182\" \
         rx=\"12\"/>\n"
        x)
    [ 28; 334; 640 ];
  text 46 113 15 "VERIFICATION";
  text 46 145 25 (Printf.sprintf "%d / %d" specs modules);
  text 46 167 13 "colocated safe Agda specifications";
  add
    "<rect class=\"track\" x=\"46\" y=\"180\" width=\"256\" height=\"7\" \
     rx=\"3\"/><rect class=\"after\" x=\"46\" y=\"180\" width=\"%.2f\" \
     height=\"7\" rx=\"3\"/>\n"
    (256. *. float specs /. float modules);
  text 46 213 13
    (Printf.sprintf "%d/%d modules with tests · %d named cases" tests modules
       cases);
  text 46 238 12 "Line/branch coverage: not measured";
  text 352 113 15 "WORKFLOWS";
  text 352 145 17 "check · fmt · lint · prove · lsp";
  text 352 169 13 "Available over the implemented subset";
  text 352 201 15 "Native build / run: pending";
  text 352 238 12 "Native implementation refinement: open";
  text 658 113 15 "PINNED STANDARD LIBRARY";
  text 658 145 25 (Printf.sprintf "%d / %d" accepted total);
  text 658 167 13
    (Printf.sprintf "modules accepted · %.1f%%"
       (100. *. float accepted /. float total));
  add
    "<rect class=\"track\" x=\"658\" y=\"180\" width=\"256\" height=\"7\" \
     rx=\"3\"/><rect class=\"after\" x=\"658\" y=\"180\" width=\"%.2f\" \
     height=\"7\" rx=\"3\"/>\n"
    (256. *. float accepted /. float total);
  text 658 213 13 "Module acceptance, not language completion";
  let date = string summary "date" in
  text 658 238 12 ("Measured " ^ String.sub date 0 (min 10 (String.length date)));
  text 28 307 20 "Full-context metavariable resolution";
  text 28 330 13
    "Median time per operation · shared Apple Silicon host · 11 batches × 128 \
     operations";
  add
    "<rect class=\"before\" x=\"28\" y=\"346\" width=\"12\" \
     height=\"8\"/><rect class=\"after\" x=\"146\" y=\"346\" width=\"12\" \
     height=\"8\"/>\n";
  text 46 355 12 "General lookup";
  text 164 355 12 "Identity path";
  let rows =
    [
      ("agda_solve_8", "Solve · 8 variables");
      ("agda_solve_32", "Solve · 32 variables");
      ("agda_solve_128", "Solve · 128 variables");
      ("agda_solve_512", "Solve · 512 variables");
      ("agda_implicit_32", "Source implicit · 32 variables");
      ("agda_check", "Complete source check");
    ]
  in
  List.iteri
    (fun index (name, label) ->
      let old, _ = measurement baseline name
      and now, _ = measurement optimized name in
      let y = 383 + (index * 45) in
      text 28 (y + 10) 13 label;
      let largest = max old now in
      add
        "<rect class=\"before\" x=\"264\" y=\"%d\" width=\"%.2f\" height=\"8\" \
         rx=\"2\"/><rect class=\"after\" x=\"264\" y=\"%d\" width=\"%.2f\" \
         height=\"8\" rx=\"2\"/>\n"
        y
        (old /. largest *. 360.)
        (y + 12)
        (now /. largest *. 360.);
      text 644 (y + 8) 12 (time old);
      text 644 (y + 23) 12 (time now);
      text 799 (y + 14) 19 (Printf.sprintf "%.2f×" (old /. now)))
    rows;
  let _, old = measurement baseline "agda_solve_512"
  and _, now = measurement optimized "agda_solve_512" in
  text 28 690 15
    (Printf.sprintf
       "512-variable heap allocation: %.0f → %.0f bytes/op (−%.1f%%)" old now
       (100. *. (1. -. (now /. old))));
  text 28 717 12
    "Isolated solver gains are not whole-compiler or upstream Agda speedups. \
     Full source timing is within noise.";
  text 28 741 12
    "Independent upstream proof checks remain required. Raw samples, source \
     hashes, and limits are linked in README.";
  add "</svg>\n";
  Buffer.contents buffer
