let describe, require, equal_int = Test.(describe, require, equal_int)
let fail = Test.fail

let () =
  describe "cargo" @@ fun it ->
  let registry = "registry+https://github.com/rust-lang/crates.io-index" in

  let string = Json.string in

  let object_ = Json.object_ in

  let dependencies =
    [
      "cranelift-codegen";
      "cranelift-frontend";
      "cranelift-jit";
      "cranelift-module";
      "cranelift-native";
      "cranelift-object";
    ]
    |> List.map (fun name ->
           object_
             [
               ("name", string name);
               ("req", string "=0.134.0");
               ("source", string registry);
             ])
  in

  let root ?(deps = dependencies) () =
    object_
      [
        ("name", string "agx-cranelift");
        ("license", string "MIT");
        ("source", Json.null);
        ("dependencies", Json.array deps);
      ]
  in

  let package ?(name = "dependency") ?(version = "1.0.0") ?(license = "MIT") ()
      =
    object_
      [
        ("name", string name);
        ("version", string version);
        ("license", string license);
        ("source", string registry);
        ("manifest_path", string (name ^ "/Cargo.toml"));
      ]
  in

  let inventory ?(name = "dependency") ?(version = "1.0.0") ?(license = "MIT")
      () =
    Printf.sprintf "| %s | %s | %s |\n" name version license
  in

  let check ?(root = root ()) ?(packages = [ package () ])
      ?(source_files = [ ("dependency/LICENSE-MIT", "Owned upstream grant.") ])
      ?(notices = inventory () ^ "\nOwned upstream grant.\n") () =
    let read path =
      match List.assoc_opt path source_files with
      | Some text -> text
      | None -> raise (Sys_error ("missing: " ^ path))
    in
    let files directory =
      List.filter_map
        (fun (path, _) ->
          if Filename.dirname path = directory then
            Some (Filename.basename path)
          else None)
        source_files
    in
    Cargo.check ~read ~files ~notices
      ~metadata:
        (Json.render (object_ [ ("packages", Json.array (root :: packages)) ]))
  in

  let accepted ?(count = 1) result =
    match result with
    | Ok actual -> equal_int ~expected:count actual
    | Error message -> fail message
  in

  let rejected result =
    require (Result.is_error result) "an incomplete license audit passed"
  in
  it "should ensure that complete inventories and grants pass" (fun () ->
      accepted (check ()));
  it "should ensure that missing rows and grants fail" (fun () ->
      rejected (check ~notices:"Owned upstream grant." ());
      rejected (check ~notices:(inventory ()) ());
      rejected (check ~packages:[ package ~version:"2.0.0" () ] ());
      rejected (check ~source_files:[] ());
      rejected (check ~source_files:[ ("dependency/LICENSE-MIT", "") ] ()));
  it "should ensure that unknown licenses require review" (fun () ->
      List.iter
        (fun license ->
          rejected
            (check
               ~packages:[ package ~license () ]
               ~notices:(inventory ~license ()) ()))
        [ "GPL-3.0-only"; "MIT AND unknown"; "" ]);
  it "should ensure that Unicode grants supplement MIT" (fun () ->
      let license = "(MIT OR Apache-2.0) AND Unicode-3.0" in
      let packages = [ package ~license () ] in
      let source_files =
        [
          ("dependency/LICENSE-MIT", "MIT grant.");
          ("dependency/LICENSE-UNICODE", "Unicode grant.");
        ]
      in
      let notices = inventory ~license () ^ "MIT grant.\nUnicode grant." in
      accepted (check ~packages ~source_files ~notices ());
      rejected
        (check ~packages ~source_files
           ~notices:(inventory ~license () ^ "MIT grant.")
           ());
      rejected
        (check ~packages
           ~source_files:[ ("dependency/LICENSE-MIT", "MIT grant.") ]
           ~notices ()));
  it "should ensure that additional notices and CRLF are preserved" (fun () ->
      let source_files =
        [
          ("dependency/LICENSE-MIT", "Line one.\r\nLine two.\r\n");
          ("dependency/NOTICE", "Additional attribution.");
        ]
      in
      let notices =
        inventory () ^ "Line one.\nLine two.\nAdditional attribution."
      in
      accepted (check ~source_files ~notices ());
      rejected
        (check ~source_files
           ~notices:(inventory () ^ "Line one.\nLine two.")
           ()));
  it "should ensure that the direct dependency boundary is exact" (fun () ->
      rejected (check ~root:(root ~deps:[] ()) ());
      rejected (check ~root:(root ~deps:(List.tl dependencies) ()) ());
      rejected
        (check ~root:(root ~deps:(List.hd dependencies :: dependencies) ()) ());
      let extra =
        object_
          [
            ("name", string "convenience");
            ("req", string "=1.0.0");
            ("source", string registry);
          ]
      in
      rejected (check ~root:(root ~deps:(extra :: dependencies) ()) ());
      let unpinned =
        object_
          [
            ("name", string "cranelift-codegen");
            ("req", string "^0.134.0");
            ("source", string registry);
          ]
      in
      rejected
        (check ~root:(root ~deps:(unpinned :: List.tl dependencies) ()) ()));
  it "should ensure that malformed and empty metadata fail closed" (fun () ->
      let check metadata =
        Cargo.check
          ~read:(fun _ -> "")
          ~files:(fun _ -> [])
          ~notices:"" ~metadata
      in
      List.iter
        (fun metadata -> rejected (check metadata))
        [ "{"; "{}"; "{\"packages\":[]}"; "{\"packages\":[],\"packages\":[]}" ]);
  it "should ensure that license sharing requires package review" (fun () ->
      let license = "Apache-2.0 WITH LLVM-exception" in
      let packages = [ package ~name:"new-package" ~license () ] in
      rejected
        (check ~packages ~source_files:[]
           ~notices:(inventory ~name:"new-package" ~license ())
           ());
      let codegen =
        package ~name:"cranelift-codegen" ~version:"0.134.0" ~license ()
      in
      let bitset =
        package ~name:"cranelift-bitset" ~version:"0.134.0" ~license ()
      in
      let notices =
        inventory ~name:"cranelift-codegen" ~version:"0.134.0" ~license ()
        ^ inventory ~name:"cranelift-bitset" ~version:"0.134.0" ~license ()
        ^ "Shared grant."
      in
      let source_files = [ ("cranelift-codegen/LICENSE", "Shared grant.") ] in
      accepted ~count:2
        (check ~packages:[ codegen; bitset ] ~source_files ~notices ());
      rejected (check ~packages:[ bitset ] ~source_files ~notices ());
      let unreviewed =
        package ~name:"cranelift-bitset" ~version:"0.134.1" ~license ()
      in
      let notices =
        notices
        ^ inventory ~name:"cranelift-bitset" ~version:"0.134.1" ~license ()
      in
      rejected
        (check ~packages:[ codegen; unreviewed ] ~source_files ~notices ()))
