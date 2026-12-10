let describe, require, equal_int = Test.(describe, require, equal_int)
let equal_string, raises, fail = Test.(equal_string, raises, fail)
let failf = Test.failf

let () =
  describe "mutants" @@ fun it ->
  let descriptions source =
    List.map
      (fun (site : Mutants.site) -> site.description)
      (Mutants.sites ~first:0 source)
  in

  let equal_strings ~expected actual =
    equal_string
      ~expected:(String.concat " | " expected)
      (String.concat " | " actual)
  in

  let parses text =
    match Parse.implementation (Lexing.from_string text) with
    | _ -> ()
    | exception error ->
        failf "instrumented text does not parse: %s\n%s"
          (Printexc.to_string error) text
  in
  it "should ensure that sites follow the source" (fun () ->
      equal_strings
        ~expected:
          [
            "condition negated";
            "< -> <=";
            "3 -> 4";
            "true flipped";
            "not removed";
            "= -> <>";
            "0 -> 1";
          ]
        (descriptions "let f x = if x < 3 then true else not (x = 0)\n");
      equal_strings
        ~expected:
          [ "right operand of && dropped"; "right operand of || dropped" ]
        (descriptions "let g a b c = a && (b || c)\n");
      equal_strings ~expected:[ "call skipped" ]
        (descriptions "let h r = incr r; !r\n"));
  it "should ensure that capacities and marked code are skipped" (fun () ->
      equal_strings ~expected:[]
        (descriptions "let t = Hashtbl.create 8\nlet a = Array.make 1024 None\n");
      equal_strings ~expected:[]
        (descriptions "let[@no_mutation] hash x = x * 31 + 7\n");
      equal_strings ~expected:[ "1 -> 2" ]
        (descriptions "let k = (65599 [@no_mutation]) + 1\n"
        |> List.filter (fun description -> description <> "+ -> -")));
  (* [assert false] has any type only while its argument is the literal. *)
  it "should ensure that assert false is left alone" (fun () ->
      equal_strings ~expected:[ "true flipped" ]
        (descriptions
           "let f = function Some x -> x | None -> assert false\n\
            let g = assert true\n"));
  (* An error may start before the wrapper it is about, at the expression that
   encloses it on the same line. *)
  it "should ensure that errors before a wrapper map to the next site"
    (fun () ->
      let source = "let f x = g (x = 0)\n" in
      let sites = Mutants.sites ~first:0 source in
      let result = Mutants.instrument source sites in
      let lines = String.split_on_char '\n' result.text in
      let line = List.length lines - 1 in
      let text = List.nth lines (line - 1) in
      require (String.starts_with ~prefix:"let f x = g " text) text;
      match Mutants.site_at result ~line ~column:10 with
      | Some id -> equal_int ~expected:(List.hd sites).id id
      | None -> fail "no site after the error position");
  it "should ensure that identifiers are numbered from first" (fun () ->
      let ids =
        List.map
          (fun (site : Mutants.site) -> site.id)
          (Mutants.sites ~first:40 "let a = 1\nlet b = 2\n")
      in
      equal_strings ~expected:[ "40"; "41" ] (List.map string_of_int ids));
  it "should ensure that positions are lines and byte columns" (fun () ->
      match Mutants.sites ~first:0 "let a =\n  f   10\n" with
      | [ site ] ->
          equal_int ~expected:2 site.line;
          equal_int ~expected:6 site.column
      | sites -> failf "expected one site, found %d" (List.length sites));
  it "should ensure that malformed sources are reported" (fun () ->
      raises ~expected:"Mutants.Syntax_error"
        ~matches:(function Mutants.Syntax_error _ -> true | _ -> false)
        (fun () -> ignore (Mutants.sites ~first:0 "let = in")));
  it "should ensure that a source without sites is unchanged" (fun () ->
      let source = "type t = A | B\n" in
      let result = Mutants.instrument source (Mutants.sites ~first:0 source) in
      equal_string ~expected:source result.text;
      equal_int ~expected:0 (List.length result.regions));
  it "should ensure that a literal is switched by its identifier" (fun () ->
      let source = "(* head *)\nlet a = 1\n" in
      let result = Mutants.instrument source (Mutants.sites ~first:7 source) in
      equal_string
        ~expected:
          "(* head *)\n\
           let __agx_mutant =\n\
          \  match Stdlib.Sys.getenv_opt \"AGX_MUTANT\" with\n\
          \  | Some text -> Stdlib.Option.value (Stdlib.int_of_string_opt \
           text) ~default:(-1)\n\
          \  | None -> -1\n\n\
           let a = (if (Stdlib.Int.equal __agx_mutant 7) then (2) else (1))\n"
        result.text);
  it "should ensure that every kind instruments to valid syntax" (fun () ->
      let source =
        "let f x y r =\n\
        \  if x < y && (x = 0 || not (y > 2)) then (incr r; x + y - 1)\n\
        \  else if true then 0 else !r\n"
      in
      let sites = Mutants.sites ~first:0 source in
      let result = Mutants.instrument source sites in
      parses result.text;
      equal_int ~expected:(List.length sites) (List.length result.regions));
  it "should ensure that nested sites do not duplicate text" (fun () ->
      (* A chain of n additions has n operator sites and n + 1 literal sites;
     each operand appears once, so the text grows linearly. *)
      let chain n =
        "let s = "
        ^ String.concat " + " (List.init (n + 1) string_of_int)
        ^ "\n"
      in
      let size n =
        let source = chain n in
        String.length
          (Mutants.instrument source (Mutants.sites ~first:0 source)).text
      in
      let small = size 10 and large = size 40 in
      require
        (large < 5 * small)
        (Printf.sprintf "text grows faster than the chain: %d then %d" small
           large);
      parses
        (Mutants.instrument (chain 40) (Mutants.sites ~first:0 (chain 40))).text);
  it "should ensure that errors map to the innermost site" (fun () ->
      let source = "let f x = if x < 3 then 1 else 2\n" in
      let sites = Mutants.sites ~first:0 source in
      let result = Mutants.instrument source sites in
      let lines = String.split_on_char '\n' result.text in
      let line, column =
        let rec find index = function
          | [] -> fail "literal 3 not found"
          | text :: rest -> (
              match String.index_opt text '3' with
              | Some column -> (index, column)
              | None -> find (index + 1) rest)
        in
        find 1 lines
      in
      let literal =
        List.find
          (fun (site : Mutants.site) -> site.description = "3 -> 4")
          sites
      in
      match Mutants.site_at result ~line ~column with
      | Some id -> equal_int ~expected:literal.id id
      | None -> fail "no site at the literal");
  it "should ensure that only errors are located" (fun () ->
      let output =
        "File \"lib/a/a.ml\", line 4, characters 2-9:\n\
         Warning 26 [unused-var]: unused variable x.\n\
         File \"lib/a/a.ml\", lines 75-81, characters 40-79:\n\
         75 | ....\n\
         Error: This expression has type int\n\
         File \"lib/b/b.ml\", line 3, characters 0-5:\n\
         Error: Unbound value y\n"
      in
      equal_strings
        ~expected:[ "lib/a/a.ml:75:40"; "lib/b/b.ml:3:0" ]
        (List.map
           (fun (location : Mutants.location) ->
             Printf.sprintf "%s:%d:%d" location.file location.line
               location.column)
           (Mutants.errors output)))
