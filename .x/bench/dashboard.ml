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
  let buffer = Buffer.create 8192 in
  let add format = Printf.bprintf buffer format in
  let text ?(class_ = "") x y size content =
    add "<text class=\"%s\" x=\"%d\" y=\"%d\" font-size=\"%d\">%s</text>\n"
      class_ x y size (escape content)
  in
  add
    "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"960\" height=\"278\" \
     viewBox=\"0 0 960 278\" role=\"img\" aria-labelledby=\"title \
     description\">\n";
  add "<title id=\"title\">agx measured progress</title>\n";
  add
    "<desc id=\"description\">Colocated safe specification models, named \
     behavior tests, pinned compatibility corpus module acceptance, and a \
     512-variable solver microbenchmark. Line/branch coverage: not measured. \
     Native implementation refinement: open. Historical solver timing is not a \
     whole-compiler or upstream Agda comparison.</desc>\n";
  add
    "<style>svg{background:#fff;color:#17212b;font-family:ui-sans-serif,system-ui,sans-serif}text{fill:currentColor}.muted{fill:#64717d}.number{font-weight:600;letter-spacing:-1px}.rule{stroke:#e4e8eb}.before{fill:#b7c0c8}.after{fill:#007f84}.accent{fill:#007f84}@media(prefers-color-scheme:dark){svg{background:#0d1117;color:#e6edf3}.muted{fill:#93a1ad}.rule{stroke:#29333d}.before{fill:#667582}.after,.accent{fill:#58d1cb}}</style>\n";
  let date = string verification "date" in
  text ~class_:"number" 28 31 22 "agx";
  text ~class_:"muted" 735 29 12
    ("Verified " ^ String.sub date 0 (min 10 (String.length date)));
  add "<path class=\"rule\" d=\"M28 49H932 M28 151H932\"/>\n";
  text ~class_:"number" 28 99 32 (Printf.sprintf "%d / %d" specs modules);
  text ~class_:"muted" 28 126 13 "modules with safe specifications";
  text ~class_:"number" 350 99 32 (string_of_int cases);
  text ~class_:"muted" 350 126 13 "named behavior tests";
  text ~class_:"number" 672 99 32 (Printf.sprintf "%d / %d" accepted total);
  text ~class_:"muted" 672 126 13 "compatibility modules accepted";
  let old, _ = measurement baseline "agda_solve_512"
  and now, _ = measurement optimized "agda_solve_512" in
  let largest = max old now in
  text 28 194 15 "512-variable metavariable solve";
  text ~class_:"muted" 28 218 12 "Isolated workload · median time";
  add
    "<rect class=\"before\" x=\"350\" y=\"184\" width=\"%.2f\" height=\"5\" \
     rx=\"2\"/><rect class=\"after\" x=\"350\" y=\"209\" width=\"%.2f\" \
     height=\"5\" rx=\"2\"/>\n"
    (old /. largest *. 320.)
    (now /. largest *. 320.);
  text ~class_:"muted" 690 191 12 ("before " ^ time old);
  text ~class_:"accent" 690 216 12 ("after " ^ time now);
  text ~class_:"number accent" 834 207 27 (Printf.sprintf "%.1f×" (old /. now));
  text ~class_:"muted" 28 258 11
    (Printf.sprintf
       "%d/%d modules have tests · Scoped models; native refinement remains \
        open."
       tests modules);
  add "</svg>\n";
  Buffer.contents buffer
