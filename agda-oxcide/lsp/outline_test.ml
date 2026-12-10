open Test_support

let () =
  describe "outline"
    (let field value name = Option.get (Json.member value name) in
     let int_field value name = Option.get (Json.integer (field value name)) in
     let outline text =
       let workspace = Workspace.create () in
       let document =
         Workspace.open_document workspace ~uri:"file:///a.agda" ~version:1
           (Source.of_string text)
       in
       match Outline.symbols document with
       | Json.Array symbols ->
           List.map
             (fun symbol ->
               let name =
                 match field symbol "name" with
                 | Json.String name -> name
                 | _ -> fail "a symbol name is not a string"
               in
               (name, int_field symbol "kind"))
             symbols
       | _ -> fail "the outline is not an array"
     in
     let equal expected actual =
       require (expected = actual)
         (Printf.sprintf "expected [%s], got [%s]"
            (String.concat "; "
               (List.map (fun (n, k) -> Printf.sprintf "%s:%d" n k) expected))
            (String.concat "; "
               (List.map (fun (n, k) -> Printf.sprintf "%s:%d" n k) actual)))
     in
     [
       it "should ensure that signatures are functions" (fun () ->
           equal
             [ ("id", 12); ("a", 12); ("b", 12) ]
             (outline
                "id : (A : Set) → A → A\n\
                 id A x = x\n\
                 a b : Set₁\n\
                 a = Set\n\
                 b = Set\n"));
       it "should ensure that datatypes list their constructors" (fun () ->
           equal
             [
               ("ℕ", 10);
               ("zero", 9);
               ("suc", 9);
               ("Colour", 10);
               ("red", 9);
               ("green", 9);
             ]
             (outline
                "data ℕ : Set where\n\
                \  zero : ℕ\n\
                \  suc : ℕ → ℕ\n\
                 data Colour : Set where\n\
                \  red green : Colour\n"));
       it "should ensure that records list their constructor and fields"
         (fun () ->
           equal
             [ ("Pair", 10); ("_,_", 9); ("fst", 8); ("snd", 8) ]
             (outline
                "record Pair (A B : Set) : Set where\n\
                \  constructor _,_\n\
                \  field\n\
                \    fst : A\n\
                \    snd : B\n"));
       it "should ensure that modules and blocks are entered in source order"
         (fun () ->
           equal
             [
               ("a", 12);
               ("M", 2);
               ("x", 12);
               ("N", 2);
               ("y", 12);
               ("p", 12);
               ("z", 12);
             ]
             (outline
                "a : Set₁\n\
                 a = Set\n\
                 module M where\n\
                \  x : Set₁\n\
                \  x = Set\n\
                \  module N where\n\
                \    y : Set₁\n\
                \    y = Set\n\
                 private\n\
                \  p : Set₁\n\
                \  p = Set\n\
                 z : Set₁\n\
                 z = Set\n"));
       it "should ensure that symbols point at the declared name" (fun () ->
           let workspace = Workspace.create () in
           let uri = "file:///a.agda" in
           let document =
             Workspace.open_document workspace ~uri ~version:1
               (Source.of_string "x : Set₁\nx = Set\n")
           in
           match Outline.symbols document with
           | Json.Array (first :: _) ->
               let location = field first "location" in
               require (field location "uri" = Json.string uri) "the uri";
               let range = field location "range" in
               equal_int ~expected:0 (int_field (field range "start") "line");
               equal_int ~expected:0
                 (int_field (field range "start") "character");
               equal_int ~expected:1 (int_field (field range "end") "character")
           | _ -> fail "expected a symbol");
       it "should ensure that unparsable sources have no outline" (fun () ->
           equal [] (outline "data where where\n");
           equal [] (outline ""));
       it "should ensure that the number of symbols is bounded" (fun () ->
           let many count =
             String.concat ""
               (List.init count (fun index ->
                    Printf.sprintf "x%d : Set₁\n" index))
           in
           equal_int ~expected:1024 (List.length (outline (many 1024)));
           raises ~expected:"a resource error"
             ~matches:(function
               | Wire.Request_error (-32001, _) -> true | _ -> false)
             (fun () -> ignore (outline (many 1025))));
     ])
