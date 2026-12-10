open Test_support

let () =
  describe "fmt"
    (let scan text = Lex.scan (Source.of_string text) in
     let fmt text = Fmt.render (scan text) in
     [
       it "should ensure that rules are idempotent and preserve layout"
         (fun () ->
           List.iter
             (fun (source, expected) ->
               let actual = fmt source in
               equal_string ~expected actual;
               equal_string ~expected:actual (fmt actual))
             [
               ("", "");
               ("  ", "");
               ("x  \n", "x\n");
               ("\tx\t\r\n", "\tx\r\n");
               ("x", "x\n");
               ("x\n \t", "x\n");
               ("x\xc2\xa0  ", "x\xc2\xa0\n");
             ]);
       it "should ensure that comments, literals, and goals are opaque"
         (fun () ->
           List.iter
             (fun text -> equal_string ~expected:(text ^ "\n") (fmt text))
             [
               "-- comment  ";
               "{- block  -}";
               "\"literal  \ninside  \"";
               "{! x  \n y !}";
             ]);
       it "should ensure that checked programs remain checked" (fun () ->
           let source = "id : {A : Set} → A → A  \nid x = x  " in
           let check text =
             match Check.run (Source.of_string text) with
             | Ok checked -> Check.declarations checked
             | Error diagnostic -> fail diagnostic.message
           in
           equal_int ~expected:(check source) (check (fmt source)));
       it "should ensure that clean strings are reused and edits are bounded"
         (fun () ->
           let source = "name\n" in
           same source (fmt source);
           raises ~expected:"edit budget exhaustion"
             ~matches:(function Fmt.Resource_exhausted -> true | _ -> false)
             (fun () -> ignore (Fmt.plan ~max_edits:0 (scan "x ")));
           raises ~expected:"invalid source"
             ~matches:(function Fmt.Invalid_source -> true | _ -> false)
             (fun () -> ignore (fmt "\xff")));
     ])
