open Test_support

let registry = "registry+https://github.com/rust-lang/crates.io-index"
let string = Json.string
let object_ = Json.object_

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

let root ?(deps = dependencies) () =
  object_
    [
      ("name", string "agx-cranelift");
      ("license", string "MIT");
      ("source", Json.null);
      ("dependencies", Json.array deps);
    ]

let package ?(name = "dependency") ?(version = "1.0.0") ?(license = "MIT") () =
  object_
    [
      ("name", string name);
      ("version", string version);
      ("license", string license);
      ("source", string registry);
      ("manifest_path", string (name ^ "/Cargo.toml"));
    ]

let inventory ?(name = "dependency") ?(version = "1.0.0") ?(license = "MIT") ()
    =
  Printf.sprintf "| %s | %s | %s |\n" name version license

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
        if Filename.dirname path = directory then Some (Filename.basename path)
        else None)
      source_files
  in
  Cargo.check ~read ~files ~notices
    ~metadata:
      (Json.render (object_ [ ("packages", Json.array (root :: packages)) ]))

let accepted ?(count = 1) result =
  match result with
  | Ok actual -> equal_int ~expected:count actual
  | Error message -> fail message

let rejected result =
  require (Result.is_error result) "an incomplete license audit passed"

let complete_inventory_and_grants_are_accepted () = accepted (check ())

let missing_rows_and_grants_are_rejected () =
  rejected (check ~notices:"Owned upstream grant." ());
  rejected (check ~notices:(inventory ()) ());
  rejected (check ~packages:[ package ~version:"2.0.0" () ] ());
  rejected (check ~source_files:[] ());
  rejected (check ~source_files:[ ("dependency/LICENSE-MIT", "") ] ())

let unknown_licenses_require_review () =
  List.iter
    (fun license ->
      rejected
        (check
           ~packages:[ package ~license () ]
           ~notices:(inventory ~license ()) ()))
    [ "GPL-3.0-only"; "MIT AND unknown"; "" ]

let unicode_grants_are_required_in_addition_to_mit () =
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
       ~notices ())

let additional_notices_and_line_endings_are_preserved () =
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
    (check ~source_files ~notices:(inventory () ^ "Line one.\nLine two.") ())

let the_direct_dependency_boundary_is_exact () =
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
  rejected (check ~root:(root ~deps:(unpinned :: List.tl dependencies) ()) ())

let malformed_or_empty_metadata_never_passes () =
  let check metadata =
    Cargo.check ~read:(fun _ -> "") ~files:(fun _ -> []) ~notices:"" ~metadata
  in
  List.iter
    (fun metadata -> rejected (check metadata))
    [ "{"; "{}"; "{\"packages\":[]}"; "{\"packages\":[],\"packages\":[]}" ]

let only_reviewed_packages_can_share_a_license () =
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
    notices ^ inventory ~name:"cranelift-bitset" ~version:"0.134.1" ~license ()
  in
  rejected (check ~packages:[ codegen; unreviewed ] ~source_files ~notices ())

let () =
  describe "cargo"
    [
      it "should ensure that complete inventories and grants pass"
        complete_inventory_and_grants_are_accepted;
      it "should ensure that missing rows and grants fail"
        missing_rows_and_grants_are_rejected;
      it "should ensure that unknown licenses require review"
        unknown_licenses_require_review;
      it "should ensure that Unicode grants supplement MIT"
        unicode_grants_are_required_in_addition_to_mit;
      it "should ensure that additional notices and CRLF are preserved"
        additional_notices_and_line_endings_are_preserved;
      it "should ensure that the direct dependency boundary is exact"
        the_direct_dependency_boundary_is_exact;
      it "should ensure that malformed and empty metadata fail closed"
        malformed_or_empty_metadata_never_passes;
      it "should ensure that license sharing requires package review"
        only_reviewed_packages_can_share_a_license;
    ]
