let describe, equal_string, assert_eq = Test.(describe, equal_string, assert_eq)

let () =
  describe "document imports" @@ fun it ->
  let diagnose ~read uri =
    let source = "module Main where\nopen import Lib\nx : Set₁\nx = U\n" in
    let input =
      ref
        [
          {|{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"capabilities":{}}}|};
          Printf.sprintf
            {|{"jsonrpc":"2.0","method":"textDocument/didOpen","params":{"textDocument":{"uri":%s,"languageId":"agda","text":%s,"version":1}}}|}
            (Json.render (Json.string uri))
            (Json.render (Json.string source));
          {|{"jsonrpc":"2.0","id":2,"method":"shutdown"}|};
          {|{"jsonrpc":"2.0","method":"exit"}|};
        ]
    in
    let output = ref [] in
    let files = { Lsp.includes = [ "/include" ]; read } in
    let status =
      Lsp.run ~files (Lsp.create ())
        ~next:(fun () ->
          match !input with
          | [] -> None
          | body :: rest ->
              input := rest;
              Some body)
        ~send:(fun body -> output := Json.parse body :: !output)
    in
    Test.equal_int ~expected:0 status;
    let diagnostics =
      List.find_map
        (fun value ->
          Option.bind (Json.member value "params") (fun params ->
              Json.member params "diagnostics"))
        !output
    in
    match diagnostics with
    | Some (Json.Array values) ->
        List.map (fun value -> Option.get (Json.member value "message")) values
    | _ -> Test.fail "expected a diagnostics notification"
  in
  it "should decode a local URI and search include roots in order" (fun () ->
      let paths = ref [] in
      let read path ~limit:_ =
        paths := path :: !paths;
        if path = "/include/Lib.agda" then
          Ok (Some (Source.of_string "module Lib where\nU : Set₁\nU = Set\n"))
        else Ok None
      in
      let messages =
        diagnose ~read "file://localhost/project%20files/Main.agda"
      in
      assert_eq ~expected:[] messages;
      assert_eq
        ~expected:[ "/project files/Lib.agda"; "/include/Lib.agda" ]
        (List.rev !paths));
  it "should stop searching when the reader refuses an import" (fun () ->
      let read path ~limit:_ =
        equal_string ~expected:"/project/Lib.agda" path;
        Error (Check.Import_read "reader refused access")
      in
      let messages = diagnose ~read "file:///project/Main.agda" in
      assert_eq ~expected:[ Json.string "reader refused access" ] messages);
  it "should keep virtual and malformed file URIs away from the reader"
    (fun () ->
      let read _ ~limit:_ = Test.fail "unexpected file read" in
      List.iter
        (fun uri ->
          assert_eq
            ~expected:[ Json.string "module not found: Lib" ]
            (diagnose ~read uri))
        [
          "untitled:Main.agda";
          "file:///project%00/Main.agda";
          "file://remote/project/Main.agda";
        ])
