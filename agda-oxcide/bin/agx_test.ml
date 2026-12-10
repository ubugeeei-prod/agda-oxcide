let describe, require, equal_int = Test.(describe, require, equal_int)
let equal_string, fail = Test.(equal_string, fail)

let () =
  describe "agx" @@ fun it ->
  let absolute path =
    if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path
    else path
  in
  let executable, fixtures =
    match Array.to_list Sys.argv with
    | [ _; agx; identity; naturals; recursion ] ->
        (absolute agx, List.map absolute [ identity; naturals; recursion ])
    | _ -> fail "agx_test expects the executable and three fixtures"
  in
  let expect ?environment ?input code arguments =
    let result = Exec.run ?environment ?input (executable :: arguments) in
    require
      (result.status = Exec.Exited code)
      (Printf.sprintf "expected exit %d: %s%s" code result.stdout result.stderr);
    result
  in
  let containing text fragment =
    require
      (Exec.contains text fragment)
      (Printf.sprintf "missing %S in %S" fragment text)
  in
  let write path text =
    Out_channel.with_open_bin path (fun channel -> output_string channel text)
  in
  let without_path =
    Unix.environment () |> Array.to_list
    |> List.filter (fun value -> not (String.starts_with ~prefix:"PATH=" value))
    |> fun retained -> Array.of_list ("PATH=/nonexistent" :: retained)
  in
  it "should handle standalone checking" (fun () ->
      containing (expect 0 [ "--help" ]).stdout "Usage: agx";
      containing (expect 0 [ "--version" ]).stdout "agx (development)";
      List.iter2
        (fun fixture declarations ->
          containing
            (expect ~environment:without_path 0 [ "check"; fixture ]).stdout
            (Printf.sprintf "(%d definitions)" declarations))
        fixtures [ 2; 6; 10 ]);
  it "should handle input limits and diagnostics" (fun () ->
      Exec.with_directory (fun directory ->
          let file name text =
            let path = Filename.concat directory name in
            write path text;
            path
          in
          let bad = file "bad.agda" "bad : Set\nbad = Set\n" in
          containing (expect 1 [ "check"; bad ]).stderr "typing: Set₁ !=< Set";
          let goal = file "goal.agda" "goal : Set\ngoal = ?\n" in
          containing (expect 1 [ "check"; goal ]).stderr "unsolved goal";
          let invalid = file "invalid.agda" "\255" in
          containing (expect 1 [ "check"; invalid ]).stderr
            "lexical: invalid UTF-8";
          let identity = List.hd fixtures in
          List.iter
            (fun arguments -> ignore (expect 2 arguments))
            [
              [ "check" ];
              [ "unknown" ];
              [ "check"; "--max-steps"; "-1"; identity ];
            ];
          ignore (expect 3 [ "check"; "--max-steps"; "0"; identity ]);
          ignore (expect 3 [ "check"; "--max-bytes"; "1"; identity ]);
          let exact = file "exact.agda" "module M where" in
          ignore (expect 0 [ "check"; "--max-bytes"; "14"; exact ]);
          write exact "module M where ";
          ignore (expect 3 [ "check"; "--max-bytes"; "14"; exact ]);
          ignore
            (expect 4 [ "check"; Filename.concat directory "missing.agda" ]));
      containing
        (expect ~input:"" 0 [ "check"; "--max-bytes"; "0"; "-" ]).stdout
        "(0 definitions)";
      containing (expect ~input:"U : Set₁\nU = Set\n" 0 [ "check"; "-" ]).stdout
        "(1 definitions)");
  it "should describe dumps as human-readable inspection output" (fun () ->
      List.iter
        (fun arguments ->
          containing (expect 0 arguments).stdout "human-readable dump")
        [ [ "dump"; "--help" ]; [ "dump"; "hir"; "--help" ] ]);
  it "should dump the same IR from a file and from standard input" (fun () ->
      let identity = List.hd fixtures in
      let input = In_channel.with_open_bin identity In_channel.input_all in
      List.iter
        (fun (stage, heading, fragments) ->
          let file = expect 0 [ "dump"; stage; identity ] in
          let piped = expect ~input 0 [ "dump"; stage; "-" ] in
          require
            (String.starts_with ~prefix:heading file.stdout)
            "missing versioned IR header";
          List.iter (containing file.stdout) fragments;
          equal_string ~expected:file.stdout piped.stdout;
          equal_string ~expected:"" file.stderr;
          equal_string ~expected:"" piped.stderr)
        [
          ("lossless", "agx-ir lossless v1\n", [ "\nconcrete\n" ]);
          ( "hir",
            "agx-ir hir v2\n",
            [ "\nfn @identity.identity :"; " → "; "return %0" ] );
        ]);
  it "should show recoverable syntax and withhold rejected checked HIR"
    (fun () ->
      let malformed =
        expect ~input:"\255" 1
          [ "dump"; "lossless"; "--diagnostics"; "compact"; "-" ]
      in
      containing malformed.stdout "agx-ir lossless v1";
      containing malformed.stdout "concrete unavailable";
      containing malformed.stderr "lexical: invalid UTF-8";
      let incomplete = expect ~input:"U :" 1 [ "dump"; "lossless"; "-" ] in
      containing incomplete.stdout "agx-ir lossless v1";
      containing incomplete.stdout "concrete unavailable";
      containing incomplete.stderr "syntax";
      let unchecked =
        expect ~input:"bad : Set\nbad = Set\n" 1 [ "dump"; "hir"; "-" ]
      in
      equal_string ~expected:"" unchecked.stdout;
      containing unchecked.stderr "typing");
  it "should report a dump limit with no partial output" (fun () ->
      let identity = List.hd fixtures in
      List.iter
        (fun stage ->
          let bounded =
            expect 3 [ "dump"; stage; "--max-dump-bytes"; "1"; identity ]
          in
          equal_string ~expected:"" bounded.stdout;
          containing bounded.stderr "resource";
          ignore
            (expect 2
               [ "dump"; stage; "--max-dump-bytes"; "1048577"; identity ]);
          ignore (expect 2 [ "dump"; stage; identity; identity ]))
        [ "lossless"; "hir" ];
      let typing = expect 3 [ "dump"; "hir"; "--max-steps"; "0"; identity ] in
      equal_string ~expected:"" typing.stdout;
      let recovery =
        expect ~input:"\255" 3
          [ "dump"; "lossless"; "--max-dump-bytes"; "1"; "-" ]
      in
      equal_string ~expected:"" recovery.stdout;
      containing recovery.stderr "resource");
  it "should handle formatting and linting" (fun () ->
      Exec.with_directory (fun directory ->
          let source = Filename.concat directory "style.agda" in
          write source "U : Set₁  \nU = Set  ";
          containing (expect 2 [ "fmt"; source; source ]).stderr
            "fmt writes one file to stdout; use --check for multiple files";
          ignore (expect 1 [ "fmt"; "--check"; source ]);
          containing (expect 1 [ "lint"; source ]).stderr "trailing whitespace";
          let formatted = (expect 0 [ "fmt"; source ]).stdout in
          write source formatted;
          ignore (expect 0 [ "fmt"; "--check"; source ]);
          equal_string ~expected:""
            (expect 0 [ "fmt"; "--check"; source; source ]).stdout;
          ignore (expect 0 [ "lint"; source ]);
          containing (expect 0 [ "check"; source ]).stdout "(1 definitions)";
          write source "\255";
          ignore (expect 1 [ "fmt"; source ]);
          write source "goal : Set\ngoal = ?\n";
          containing (expect 1 [ "lint"; source ]).stderr
            "visible unsolved goal"));
  it "should ensure that rendered proofs check again" (fun () ->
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
          ignore (expect 1 [ "prove"; source ])));
  it "should handle several files on several domains" (fun () ->
      Exec.with_directory (fun directory ->
          let file name text =
            let path = Filename.concat directory name in
            write path text;
            path
          in
          let good =
            List.init 24 (fun index ->
                file
                  (Printf.sprintf "good%02d.agda" index)
                  (String.concat ""
                     (List.init (index + 1) (fun level ->
                          Printf.sprintf "U%d : Set₁\nU%d = Set\n" level level))))
          in
          (* What is printed does not depend on the number of domains. *)
          let in_turn = expect 0 ([ "check"; "--jobs"; "1" ] @ good) in
          let together = expect 0 ([ "check"; "--jobs"; "8" ] @ good) in
          let default = expect 0 ("check" :: good) in
          equal_string ~expected:in_turn.stdout together.stdout;
          equal_string ~expected:in_turn.stdout default.stdout;
          equal_int ~expected:24
            (List.length
               (List.filter
                  (fun line -> line <> "")
                  (String.split_on_char '\n' together.stdout)));
          containing together.stdout "good23.agda (24 definitions)";
          (* The first failing file ends the output where it would in turn: the
         files before it are reported, the ones after it are not. *)
          let bad = file "bad.agda" "bad : Set\nbad = Set\n" in
          let worse = file "worse.agda" "worse : Set\nworse = ?\n" in
          let mixed =
            List.filteri (fun index _ -> index < 3) good
            @ [ bad ]
            @ List.filteri (fun index _ -> index >= 3 && index < 6) good
            @ [ worse ]
          in
          List.iter
            (fun jobs ->
              let result = expect 1 ([ "check"; "--jobs"; jobs ] @ mixed) in
              containing result.stdout "good02.agda";
              require
                (not (Exec.contains result.stdout "good03.agda"))
                "a file after the failure was reported";
              containing result.stderr "bad.agda:2:7";
              containing result.stderr "typing: Set₁ !=< Set";
              require
                (not (Exec.contains result.stderr "worse.agda"))
                "a later failure was reported")
            [ "1"; "4" ];
          (* A missing file is an I/O failure for that file only. *)
          let missing = Filename.concat directory "missing.agda" in
          let result =
            expect 4
              ([ "check"; "--jobs"; "4" ] @ [ List.hd good; missing; bad ])
          in
          containing result.stdout "good00.agda";
          containing result.stderr "missing.agda: io:";
          (* With several domains every file has the whole step budget. *)
          ignore
            (expect 3 ([ "check"; "--jobs"; "4"; "--max-steps"; "0" ] @ good));
          List.iter
            (fun arguments -> ignore (expect 2 arguments))
            [
              [ "check"; "--jobs"; "0"; List.hd good ];
              [ "check"; "--jobs"; "-2"; List.hd good ];
              [ "lint"; "--jobs"; "2"; List.hd good ];
            ]);
      (* Standard input is read by the calling domain, so it is checked in turn
     with the files around it. *)
      let identity = List.hd fixtures in
      let result =
        expect ~input:"U : Set₁\nU = Set\n" 0
          [ "check"; "--jobs"; "4"; identity; "-"; identity ]
      in
      containing result.stdout "<stdin> (1 definitions)");
  it "should resolve imports from a parsed qualified module header" (fun () ->
      Exec.with_directory (fun directory ->
          let nested = Filename.concat directory "Nested" in
          Unix.mkdir nested 0o700;
          let root = Filename.concat nested "Root.agda" in
          write
            (Filename.concat directory "Dependency.agda")
            "module Dependency where\nU : Set₁\nU = Set\n";
          write root
            "module Nested.Root where\n\
             open import Dependency\n\
             V : Set₁\n\
             V = U\n";
          equal_string
            ~expected:(Printf.sprintf "checked %s (1 definitions)\n" root)
            (expect 0 [ "check"; root ]).stdout;
          containing (expect 0 [ "dump"; "hir"; root ]).stdout "agx-ir hir v2";
          equal_string
            ~expected:(Printf.sprintf "no goals %s\n" root)
            (expect 0 [ "prove"; root ]).stdout));
  it "should report import read failures in input order on every domain"
    (fun () ->
      Exec.with_directory (fun directory ->
          let good = Filename.concat directory "Good.agda" in
          let root = Filename.concat directory "Root.agda" in
          let fallback = Filename.concat directory "fallback" in
          write good "module Good where\n";
          write root "module Root where\nopen import Broken\n";
          Unix.mkdir (Filename.concat directory "Broken.agda") 0o700;
          Unix.mkdir fallback 0o700;
          write (Filename.concat fallback "Broken.agda") "module Broken where\n";
          let paths = [ "--include"; fallback; good; root; good ] in
          let serial = expect 4 ([ "check"; "--jobs"; "1" ] @ paths) in
          let parallel = expect 4 ([ "check"; "--jobs"; "2" ] @ paths) in
          equal_string
            ~expected:(Printf.sprintf "checked %s (0 definitions)\n" good)
            parallel.stdout;
          equal_string ~expected:serial.stdout parallel.stdout;
          containing serial.stderr "agx: io:";
          equal_string ~expected:serial.stderr parallel.stderr;
          List.iter
            (fun command ->
              let result =
                expect 4 (command @ [ "--include"; fallback; root ])
              in
              equal_string ~expected:"" result.stdout;
              equal_string ~expected:serial.stderr result.stderr)
            [ [ "prove" ]; [ "dump"; "hir" ] ]));
  it "should handle standalone language server" (fun () ->
      let frame message =
        Printf.sprintf "Content-Length: %d\r\n\r\n%s" (String.length message)
          message
      in
      let input =
        List.map frame
          [
            "{";
            "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"initialize\",\"params\":{\"capabilities\":{}}}";
            "{\"jsonrpc\":\"2.0\",\"id\":2,\"method\":\"shutdown\"}";
            "{\"jsonrpc\":\"2.0\",\"method\":\"exit\"}";
          ]
        |> String.concat ""
      in
      let result = expect ~environment:without_path ~input 0 [ "lsp" ] in
      equal_string ~expected:"" result.stderr;
      containing result.stdout "\"positionEncoding\":\"utf-16\"";
      containing result.stdout "\"code\":-32700";
      let headers =
        String.split_on_char '\n' result.stdout
        |> List.filter (fun line -> Exec.contains line "Content-Length:")
      in
      equal_int ~expected:3 (List.length headers);
      containing (expect ~input:"Content-Length: -1\r\n\r\n" 2 [ "lsp" ]).stderr
        "protocol: invalid Content-Length";
      let incomplete = expect ~input:"Content-Length: 2\r\n\r\n{" 2 [ "lsp" ] in
      equal_string ~expected:"" incomplete.stdout;
      equal_string ~expected:"agx: protocol: truncated message body\n"
        incomplete.stderr;
      ignore (expect ~input:"" 1 [ "lsp" ]));
  it
    "should ensure that rich, compact, and JSON diagnostics share source \
     ownership" (fun () ->
      Exec.with_directory (fun directory ->
          let broken = Filename.concat directory "Broken.agda" in
          let root = Filename.concat directory "Root.agda" in
          write broken "module Broken where\nbad : Set\nbad = Set\n";
          write root "module Root where\nopen import Broken\n";
          let rich =
            expect 1
              [ "check"; "--diagnostics"; "rich"; "--color"; "never"; root ]
          in
          containing rich.stderr "bad = ⟦Set⟧";
          containing rich.stderr "Broken.agda:3:7";
          let compact =
            expect 1 [ "check"; "--diagnostics"; "compact"; root ]
          in
          equal_int ~expected:2
            (List.length (String.split_on_char '\n' compact.stderr));
          containing compact.stderr "typing: Set₁ !=< Set";
          let json = expect 1 [ "check"; "--diagnostics"; "json"; root ] in
          containing json.stderr "\"schema\":1";
          containing json.stderr "\"message\":\"Set₁ !=< Set\"";
          require
            (not (String.contains json.stderr '\027'))
            "JSON contains terminal color";
          let style = Filename.concat directory "Style.agda" in
          write style "U : Set₁  \nU = Set\n";
          containing
            (expect 1 [ "lint"; "--diagnostics"; "json"; style ]).stderr
            "\"replacement\":\"\"";
          let colored = expect 1 [ "check"; "--color"; "always"; root ] in
          require
            (String.contains colored.stderr '\027')
            "explicit rich color was ignored";
          ignore (expect 2 [ "check"; "--diagnostics"; "unknown"; root ])))
