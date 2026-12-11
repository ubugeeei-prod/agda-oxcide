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

let median values =
  match List.sort Float.compare values with
  | [] -> invalid_arg "Dashboard: no samples"
  | values ->
      let size = List.length values in
      let middle = size / 2 in
      let upper = List.nth values middle in
      if size mod 2 = 0 then (List.nth values (middle - 1) +. upper) /. 2.
      else upper

let serial_comparison csv =
  let append (before, after) line =
    match String.split_on_char ',' line with
    | [ "properties_32"; pair; _; variant; wall; _; _; _ ] -> (
        match (int_of_string_opt pair, Int64.of_string_opt wall) with
        | Some pair, Some wall when pair > 0 && wall > 0L -> (
            let sample = (pair, Int64.to_float wall) in
            match variant with
            | "before" -> (sample :: before, after)
            | "after" -> (before, sample :: after)
            | _ -> invalid_arg "Dashboard: unknown serial sample variant")
        | _ -> invalid_arg "Dashboard: invalid serial measurement")
    | "properties_32" :: _ -> invalid_arg "Dashboard: malformed serial sample"
    | _ -> (before, after)
  in
  match String.split_on_char '\n' csv with
  | "workload,pair,order,variant,wall_ns,instructions,cycles,peak_rss_bytes"
    :: rows ->
      let before, after = List.fold_left append ([], []) rows in
      let ids samples = List.map fst samples |> List.sort Int.compare in
      let pairs = ids before in
      if pairs <> ids after || pairs <> List.sort_uniq Int.compare pairs then
        invalid_arg "Dashboard: unmatched serial samples";
      ( median (List.map snd before),
        median (List.map snd after),
        List.length pairs )
  | _ -> invalid_arg "Dashboard: missing serial sample header"

let count value =
  let digits = string_of_int value in
  let size = String.length digits in
  let buffer = Buffer.create (size + (size / 3)) in
  String.iteri
    (fun index digit ->
      if index > 0 && (size - index) mod 3 = 0 then Buffer.add_char buffer ',';
      Buffer.add_char buffer digit)
    digits;
  Buffer.contents buffer

let seconds ns = Printf.sprintf "%.2f s" (ns /. 1e9)

(* The figures that the dashboard shows, read from validated inputs. *)
type figures = {
  modules : int;
  specs : int;
  tests : int;
  cases : int;
  total : int;
  accepted : int;
  revision : string;
  old : float;
  now : float;
  pairs : int;
  date : string;
}

let figures ~verification ~compatibility ~serial =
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
  if
    integer summary "incomplete" <> 0
    || field compatibility "working_tree" <> Json.bool false
  then invalid_arg "Dashboard: expected a complete compatibility snapshot";
  let revision = string compatibility "compiler_revision" in
  if String.length revision < 7 then
    invalid_arg "Dashboard: missing compatibility revision";
  let old, now, pairs = serial_comparison serial in
  let date = string verification "date" in
  {
    modules;
    specs;
    tests;
    cases;
    total;
    accepted;
    revision;
    old;
    now;
    pairs;
    date;
  }

let svg
    {
      modules;
      specs;
      tests;
      cases;
      total;
      accepted;
      revision;
      old;
      now;
      pairs;
      date;
    } =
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
     behavior tests, pinned compatibility corpus module acceptance, and median \
     wall time for serial checking of 32 roots importing Data.Nat.Properties. \
     Coverage indicators count modules and cases. Native implementation \
     refinement: open.</desc>\n";
  add
    "<style>svg{background:#fff;color:#17212b;font-family:ui-sans-serif,system-ui,sans-serif}text{fill:currentColor}.muted{fill:#64717d}.number{font-weight:600;letter-spacing:-1px}.rule{stroke:#e4e8eb}.before{fill:#b7c0c8}.after{fill:#007f84}.accent{fill:#007f84}@media(prefers-color-scheme:dark){svg{background:#0d1117;color:#e6edf3}.muted{fill:#93a1ad}.rule{stroke:#29333d}.before{fill:#667582}.after,.accent{fill:#58d1cb}}</style>\n";
  text ~class_:"number" 28 31 22 "agx";
  text ~class_:"muted" 735 29 12
    ("Verified " ^ String.sub date 0 (min 10 (String.length date)));
  add "<path class=\"rule\" d=\"M28 49H932 M28 151H932\"/>\n";
  text ~class_:"number" 28 99 32 (count specs ^ " / " ^ count modules);
  text ~class_:"muted" 28 126 13 "modules with safe specifications";
  text ~class_:"number" 350 99 32 (count cases);
  text ~class_:"muted" 350 126 13 "named behavior tests";
  text ~class_:"number" 672 99 32 (count accepted ^ " / " ^ count total);
  text ~class_:"muted" 672 126 13
    ("pinned modules accepted · " ^ String.sub revision 0 7);
  let largest = max old now in
  text 28 185 15 "Serial checking";
  text ~class_:"muted" 28 205 12 "32 roots importing Data.Nat.Properties";
  text ~class_:"muted" 28 224 12
    (Printf.sprintf "Median wall time · %d paired runs" pairs);
  add
    "<rect class=\"before\" x=\"350\" y=\"184\" width=\"%.2f\" height=\"5\" \
     rx=\"2\"/><rect class=\"after\" x=\"350\" y=\"209\" width=\"%.2f\" \
     height=\"5\" rx=\"2\"/>\n"
    (old /. largest *. 320.)
    (now /. largest *. 320.);
  text ~class_:"muted" 690 191 12 ("Before · " ^ seconds old);
  text ~class_:"accent" 690 216 12 ("Shared · " ^ seconds now);
  text ~class_:"number accent" 834 207 27 (Printf.sprintf "%.1f×" (old /. now));
  text ~class_:"muted" 28 258 11
    (count tests ^ " / " ^ count modules
   ^ " modules have tests · Native refinement remains open");
  add "</svg>\n";
  Buffer.contents buffer

let render ~verification ~compatibility ~serial =
  svg (figures ~verification ~compatibility ~serial)
