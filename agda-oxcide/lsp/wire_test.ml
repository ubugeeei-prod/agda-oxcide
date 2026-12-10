open Test_support

let () =
  describe "wire"
    (let object_ = Json.object_ in
     let field value name = Option.get (Json.member value name) in
     let int_field value name = Option.get (Json.integer (field value name)) in
     let rejected code run =
       raises
         ~expected:(Printf.sprintf "request error %d" code)
         ~matches:(function
           | Wire.Request_error (found, _) -> found = code | _ -> false)
         (fun () -> ignore (run ()))
     in
     [
       it "should ensure that fields are required and typed" (fun () ->
           let value =
             object_ [ ("name", Json.string "x"); ("count", Json.int 3) ]
           in
           equal_string ~expected:"x" (Wire.text (Wire.required value "name"));
           equal_int ~expected:3 (Wire.integer (Wire.required value "count"));
           rejected (-32602) (fun () -> Wire.required value "missing");
           rejected (-32602) (fun () -> Wire.text (Wire.required value "count"));
           rejected (-32602) (fun () ->
               Wire.integer (Wire.required value "name"));
           rejected (-32602) (fun () -> Wire.require_object (Json.string "x"));
           require (Wire.require_object value == value) "an object was copied");
       it "should ensure that integers are signed 32-bit" (fun () ->
           equal_int ~expected:2147483647 (Wire.integer (Json.int 2147483647));
           equal_int ~expected:(-2147483648)
             (Wire.integer (Json.int (-2147483648)));
           rejected (-32602) (fun () -> Wire.integer (Json.int 2147483648));
           rejected (-32602) (fun () -> Wire.integer (Json.int (-2147483649))));
       it "should ensure that parameters must be an object" (fun () ->
           let request params : Json_rpc.request =
             { id = None; method_ = "m"; params }
           in
           let value = object_ [ ("a", Json.int 1) ] in
           require
             (Wire.params (request (Some value)) == value)
             "the parameters";
           rejected (-32602) (fun () -> Wire.params (request None));
           rejected (-32602) (fun () ->
               Wire.params (request (Some (Json.array [])))));
       it "should ensure that long text is cut at a scalar boundary" (fun () ->
           equal_string ~expected:"short" (Wire.bounded_text "short");
           let exact = String.make 4096 'a' in
           require
             (Wire.bounded_text exact == exact)
             "text at the limit was copied";
           equal_int ~expected:4096
             (String.length (Wire.bounded_text (String.make 5000 'a')));
           (* "é" is two bytes. With one byte before it, the 4096th byte is the first
     half of a scalar, which must not be kept. *)
           let odd = "a" ^ String.concat "" (List.init 3000 (fun _ -> "é")) in
           let cut = Wire.bounded_text odd in
           equal_int ~expected:4095 (String.length cut);
           require (String.is_valid_utf_8 cut) "the cut text is not valid UTF-8";
           require
             (String.starts_with ~prefix:cut odd)
             "the cut text is not a prefix");
       it "should ensure that ranges use UTF-16 positions" (fun () ->
           let workspace = Workspace.create () in
           let document =
             Workspace.open_document workspace ~uri:"file:///a.agda" ~version:1
               (Source.of_string "x\n𝔸𝔹 y\n")
           in
           (* "y" starts after two astral scalars and a space: 2 + 2 + 1 code units. *)
           let range = Wire.range document 11 1 in
           equal_int ~expected:1 (int_field (field range "start") "line");
           equal_int ~expected:5 (int_field (field range "start") "character");
           equal_int ~expected:6 (int_field (field range "end") "character");
           let diagnostic =
             Wire.diagnostic document ~severity:1 ~start:0 ~length:1 "m"
           in
           equal_int ~expected:1 (int_field diagnostic "severity");
           require (field diagnostic "source" = Json.string "agx") "the source");
       it
         "should ensure that published diagnostics carry a version only when \
          given" (fun () ->
           let params message = field message "params" in
           let with_version = params (Wire.publish ~uri:"u" ~version:(-4) []) in
           equal_int ~expected:(-4) (int_field with_version "version");
           let without = params (Wire.publish ~uri:"u" []) in
           require
             (Json.member without "version" = None)
             "an absent version was sent";
           require
             (field without "diagnostics" = Json.array [])
             "the diagnostics");
       it "should ensure that absent nested objects read as empty" (fun () ->
           let value =
             object_ [ ("a", object_ [ ("b", object_ [ ("c", Json.int 1) ]) ]) ]
           in
           equal_int ~expected:1
             (int_field (Wire.object_path value [ "a"; "b" ]) "c");
           require
             (Wire.object_path value [ "a"; "x"; "y" ] = object_ [])
             "a missing path";
           rejected (-32602) (fun () ->
               Wire.object_path (object_ [ ("a", Json.int 1) ]) [ "a" ]));
       it "should ensure that a request names an open document" (fun () ->
           let workspace = Workspace.create () in
           let uri = "file:///a.agda" in
           let params =
             object_ [ ("textDocument", object_ [ ("uri", Json.string uri) ]) ]
           in
           rejected (-32602) (fun () -> Wire.document workspace params);
           let opened =
             Workspace.open_document workspace ~uri ~version:1
               (Source.of_string "")
           in
           let identifier, found = Wire.document workspace params in
           require (found == opened) "another document was found";
           require (field identifier "uri" = Json.string uri) "the identifier";
           rejected (-32602) (fun () -> Wire.document workspace (object_ [])));
     ])
