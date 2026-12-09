open Test_support

let absolute path =
  if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path
  else path

let executable = ref ""
let fixtures = ref []

let expect ?environment ?input code arguments =
  let result = Exec.run ?environment ?input (!executable :: arguments) in
  require
    (result.status = Exec.Exited code)
    (Printf.sprintf "expected exit %d: %s%s" code result.stdout result.stderr);
  result

let containing text fragment =
  require
    (Exec.contains text fragment)
    (Printf.sprintf "missing %S in %S" fragment text)

let write path text =
  Out_channel.with_open_bin path (fun channel -> output_string channel text)

let without_path =
  Unix.environment () |> Array.to_list
  |> List.filter (fun value -> not (String.starts_with ~prefix:"PATH=" value))
  |> fun retained -> Array.of_list ("PATH=/nonexistent" :: retained)

let standalone_checking_uses_no_developer_executable () =
  containing (expect 0 [ "--help" ]).stdout "Usage: agx";
  containing (expect 0 [ "--version" ]).stdout "agx (development)";
  List.iter2
    (fun fixture declarations ->
      containing
        (expect ~environment:without_path 0 [ "check"; fixture ]).stdout
        (Printf.sprintf "(%d definitions)" declarations))
    !fixtures [ 2; 6; 10 ]

let input_diagnostics_and_exit_statuses_are_distinct () =
  Exec.with_directory (fun directory ->
      let file name text =
        let path = Filename.concat directory name in
        write path text;
        path
      in
      let bad = file "bad.agda" "bad : Set\nbad = Set\n" in
      containing (expect 1 [ "check"; bad ]).stderr "typing: type mismatch";
      let goal = file "goal.agda" "goal : Set\ngoal = ?\n" in
      containing (expect 1 [ "check"; goal ]).stderr "unsolved goal";
      let invalid = file "invalid.agda" "\255" in
      containing (expect 1 [ "check"; invalid ]).stderr "lexical: invalid UTF-8";
      let identity = List.hd !fixtures in
      List.iter
        (fun arguments -> ignore (expect 2 arguments))
        [
          [ "check" ]; [ "unknown" ]; [ "check"; "--max-steps"; "-1"; identity ];
        ];
      ignore (expect 3 [ "check"; "--max-steps"; "0"; identity ]);
      ignore (expect 3 [ "check"; "--max-bytes"; "1"; identity ]);
      let exact = file "exact.agda" "module M where" in
      ignore (expect 0 [ "check"; "--max-bytes"; "14"; exact ]);
      write exact "module M where ";
      ignore (expect 3 [ "check"; "--max-bytes"; "14"; exact ]);
      ignore (expect 4 [ "check"; Filename.concat directory "missing.agda" ]));
  containing (expect ~input:"" 0 [ "check"; "--max-bytes"; "0"; "-" ]).stdout
    "(0 definitions)";
  containing (expect ~input:"U : Set₁\nU = Set\n" 0 [ "check"; "-" ]).stdout
    "(1 definitions)"

let formatting_and_linting_share_source_behavior () =
  Exec.with_directory (fun directory ->
      let source = Filename.concat directory "style.agda" in
      write source "U : Set₁  \nU = Set  ";
      ignore (expect 1 [ "fmt"; "--check"; source ]);
      containing (expect 1 [ "lint"; source ]).stderr "trailing whitespace";
      let formatted = (expect 0 [ "fmt"; source ]).stdout in
      write source formatted;
      ignore (expect 0 [ "fmt"; "--check"; source ]);
      ignore (expect 0 [ "lint"; source ]);
      containing (expect 0 [ "check"; source ]).stdout "(1 definitions)";
      write source "\255";
      ignore (expect 1 [ "fmt"; source ]);
      write source "goal : Set\ngoal = ?\n";
      containing (expect 1 [ "lint"; source ]).stderr "visible unsolved goal")

let rendered_proofs_check_again_as_source () =
  Exec.with_directory (fun directory ->
      let source = Filename.concat directory "proof.agda" in
      let signature = "id : (A : Set) → A → A\nid = " in
      write source (signature ^ "?\n");
      let proof = (expect 0 [ "prove"; source ]).stdout in
      (match String.split_on_char '\n' proof with
      | header :: candidate :: _ ->
          require
            (String.starts_with ~prefix:"proof " header)
            "missing proof header";
          write source (signature ^ candidate ^ "\n")
      | _ -> fail "missing rendered proof");
      containing (expect 0 [ "check"; source ]).stdout "(1 definitions)";
      write source (signature ^ "?\n");
      ignore (expect 3 [ "prove"; "--max-search"; "0"; source ]);
      write source "goal : Set\ngoal = ?\n";
      ignore (expect 1 [ "prove"; source ]))

let language_server_uses_standalone_framed_io () =
  let frame message =
    Printf.sprintf "Content-Length: %d\r\n\r\n%s" (String.length message)
      message
  in
  let input =
    List.map frame
      [
        "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"initialize\",\"params\":{\"capabilities\":{}}}";
        "{\"jsonrpc\":\"2.0\",\"id\":2,\"method\":\"shutdown\"}";
        "{\"jsonrpc\":\"2.0\",\"method\":\"exit\"}";
      ]
    |> String.concat ""
  in
  let result = expect ~environment:without_path ~input 0 [ "lsp" ] in
  equal_string ~expected:"" result.stderr;
  containing result.stdout "\"positionEncoding\":\"utf-16\"";
  let headers =
    String.split_on_char '\n' result.stdout
    |> List.filter (fun line -> Exec.contains line "Content-Length:")
  in
  equal_int ~expected:2 (List.length headers);
  containing (expect ~input:"Content-Length: -1\r\n\r\n" 2 [ "lsp" ]).stderr
    "protocol: invalid Content-Length";
  ignore (expect ~input:"" 1 [ "lsp" ])

let () =
  match Array.to_list Sys.argv with
  | [ _; agx; identity; naturals; recursion ] ->
      executable := absolute agx;
      fixtures := List.map absolute [ identity; naturals; recursion ];
      run "agx"
        [
          case "standalone checking"
            standalone_checking_uses_no_developer_executable;
          case "input limits and diagnostics"
            input_diagnostics_and_exit_statuses_are_distinct;
          case "formatting and linting"
            formatting_and_linting_share_source_behavior;
          case "rendered proofs check again"
            rendered_proofs_check_again_as_source;
          case "standalone language server"
            language_server_uses_standalone_framed_io;
        ]
  | _ -> fail "agx_test expects the executable and three fixtures"
