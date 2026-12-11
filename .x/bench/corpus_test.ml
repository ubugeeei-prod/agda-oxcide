let describe, require, equal_int = Test.(describe, require, equal_int)
let equal_string, raises, fail = Test.(equal_string, raises, fail)
let self = Exec.absolute Sys.executable_name

let mock_checker () =
  if Filename.basename Sys.argv.(0) = "checker" then
    let file = Sys.argv.(Array.length Sys.argv - 1) in
    match Filename.basename file with
    | "A.agda" when Array.mem "--no-libraries" Sys.argv ->
        Printf.eprintf "%s:1:1: typing: needs its library\n" file;
        exit 1
    | "A.agda" ->
        Printf.eprintf "%s:1:1: warning: [EmptyWhere] Empty where block\n" file;
        Printf.printf "checked %s (1 definitions)\n" file;
        exit 0
    | "B.agda" ->
        Printf.eprintf "%s:1:1: typing: rejected\n" file;
        exit 1
    | _ ->
        Printf.eprintf "%s: internal failure\n" file;
        exit 70

let () =
  mock_checker ();
  describe "corpus" @@ fun it ->
  it "should distinguish rejection from incomplete execution" (fun () ->
      let file = "A.agda" in
      let check status stdout stderr expected =
        let result = { Exec.status; stdout; stderr } in
        equal_string ~expected (Corpus.label (Corpus.classify file result))
      in
      check (Exited 0) "checked A.agda (0 definitions)\n" "" "accepted";
      check (Exited 0) "checked B.agda (0 definitions)\n" "" "process_failure";
      (* Warnings on standard error do not make an acceptance a failure. *)
      let warning = "A.agda:3:1: warning: [EmptyWhere] Empty `where' block\n" in
      check (Exited 0) "checked A.agda (0 definitions)\n" warning "accepted";
      check (Exited 0) "checked A.agda (0 definitions)\n" (warning ^ warning)
        "accepted";
      check (Exited 0) "checked A.agda (0 definitions)\n" "agx: crashed\n"
        "process_failure";
      check (Exited 0) "checked A.agda (0 definitions)\n"
        "B.agda:3:1: warning: [EmptyWhere] Empty `where' block\n"
        "process_failure";
      check (Exited 0) "checked A.agda (0 definitions)\n"
        "A.agda:3:1: typing: rejected\n" "process_failure";
      check (Exited 0) "checked A.agda (0 definitions)\n"
        "A.agda:x:1: warning: [EmptyWhere] Empty `where' block\n"
        "process_failure";
      check (Exited 0) "checked A.agda (0 definitions)\n"
        "A.agda:3:y: warning: [EmptyWhere] Empty `where' block\n"
        "process_failure";
      check (Exited 0) "checked A.agda (0 definitions)\n"
        "A.agda: warning: [EmptyWhere] Empty `where' block\n" "process_failure";
      check (Exited 1) "" "typing error" "rejected";
      check (Exited 2) "" "usage" "process_failure";
      check (Exited 3) "" "budget" "resource";
      check (Exited 4) "" "I/O error" "io";
      check (Exited 70) "" "internal error" "internal";
      check (Signaled Sys.sigkill) "" "" "process_failure";
      check Timed_out "" "" "timeout");
  (* Fixture repositories and their reports, for the cases below. *)
  let write path content =
    Out_channel.with_open_bin path (fun channel ->
        output_string channel content)
  in
  let read path =
    In_channel.with_open_bin path In_channel.input_all |> Json.parse
  in
  let field name object_ = Option.get (Json.member object_ name) in
  let integer name object_ = Option.get (Json.integer (field name object_)) in
  let text name object_ =
    match field name object_ with
    | Json.String value -> value
    | _ -> fail ("expected string for " ^ name)
  in
  let command arguments =
    let result = Exec.run arguments in
    require (result.status = Exec.Exited 0) (result.stdout ^ result.stderr);
    String.trim result.stdout
  in
  let with_fixture sources action =
    Exec.with_directory (fun directory ->
        Exec.in_directory directory (fun () ->
            let git args =
              command ("git" :: "-c" :: "core.hooksPath=/dev/null" :: args)
            in
            let commit command =
              ignore
                (command
                   [
                     "-c";
                     "user.email=fixture@example.invalid";
                     "-c";
                     "user.name=Fixture";
                     "commit";
                     "--no-gpg-sign";
                     "--no-verify";
                     "-qm";
                     "fixture";
                   ])
            in
            let path = ".x/fixtures/git/example" in
            List.iter
              (fun path -> Unix.mkdir path 0o700)
              [ ".x"; ".x/fixtures"; ".x/fixtures/git"; path; path ^ "/src" ];
            ignore (git [ "init"; "-q"; "--template=" ]);
            let fixture args = git ([ "-C"; path ] @ args) in
            ignore (fixture [ "init"; "-q"; "--template=" ]);
            List.iter
              (fun name -> write (Filename.concat path name) "")
              ("outside.agda" :: "src/input.txt" :: sources);
            ignore (fixture [ "add"; "." ]);
            commit fixture;
            let revision = fixture [ "rev-parse"; "HEAD" ] in
            ignore
              (git
                 [
                   "update-index";
                   "--add";
                   "--cacheinfo";
                   "160000," ^ revision ^ "," ^ path;
                 ]);
            let document =
              Printf.sprintf
                {|{"schema":1,"fixtures":[{"name":"example","path":"%s","release":"test","revision":"%s","oracle_version":"2.8.0","notices":{"LICENSE":"none"},"entrypoints":[],"flags":[],"coverage_roots":["src"],"include":["%s/src"]}]}|}
                path revision path
            in
            write ".x/fixtures/manifest.json" document;
            ignore (git [ "add"; ".x/fixtures/manifest.json" ]);
            commit git;
            let executable = Filename.concat directory "checker" in
            Unix.symlink self executable;
            action executable revision path))
  in
  it "should report tracked sources in order and refuse modified inputs"
    (fun () ->
      with_fixture [ "src/B.agda"; "src/A.agda" ]
        (fun executable revision path ->
          Corpus.run ~jobs:2 ~fixture:(Some "example") ~output:(Some "results")
            executable;
          let report = read "results/results.json" in
          let summary = field "summary" report in
          equal_int ~expected:2 (integer "total" summary);
          equal_int ~expected:1 (integer "accepted" summary);
          equal_int ~expected:0 (integer "incomplete" summary);
          (match field "fixtures" report with
          | Json.Array [ fixture ] ->
              equal_string ~expected:revision (text "revision" fixture);
              equal_int ~expected:1 (integer "accepted_with_warnings" fixture)
          | _ -> fail "expected one fixture in snapshot");
          (match read "results/example.json" with
          | Json.Array [ accepted; rejected ] ->
              equal_string ~expected:(path ^ "/src/A.agda")
                (text "file" accepted);
              equal_string ~expected:"accepted" (text "outcome" accepted);
              require
                (field "accepted" accepted = Json.bool true
                && field "accepted" rejected = Json.bool false)
                "accepted is recorded apart from the outcome";
              (match field "warnings" accepted with
              | Json.Array [ Json.String warning ] ->
                  require
                    (String.ends_with ~suffix:"Empty where block" warning)
                    warning
              | _ -> fail "expected one warning");
              equal_string ~expected:(path ^ "/src/B.agda")
                (text "file" rejected);
              equal_string ~expected:"rejected" (text "outcome" rejected)
          | _ -> fail "expected two source outcomes");
          write (path ^ "/src/B.agda") "changed";
          raises ~expected:"modified fixture"
            ~matches:(function
              | Failure message -> Test.contains message "has changes"
              | _ -> false)
            (fun () ->
              Corpus.run ~jobs:2 ~fixture:None ~output:(Some "dirty") executable);
          require (not (Sys.file_exists "dirty")) "dirty inputs left a snapshot"));
  it "should check without libraries only when asked" (fun () ->
      with_fixture [ "src/A.agda" ] (fun executable _ _ ->
          Corpus.run ~libraries:false ~jobs:1 ~fixture:None
            ~output:(Some "results") executable;
          let summary = read "results/results.json" |> field "summary" in
          equal_int ~expected:0 (integer "accepted" summary)));
  it "should retain every row when a check is incomplete" (fun () ->
      with_fixture [ "src/A.agda"; "src/Crash.agda" ] (fun executable _ _ ->
          raises ~expected:"incomplete run"
            ~matches:(function
              | Failure message -> String.equal message "1 incomplete checks"
              | _ -> false)
            (fun () ->
              Corpus.run ~jobs:2 ~fixture:None ~output:(Some "results")
                executable);
          let summary = read "results/results.json" |> field "summary" in
          equal_int ~expected:1 (integer "incomplete" summary);
          match read "results/example.json" with
          | Json.Array [ accepted; crash ] ->
              equal_string ~expected:"accepted" (text "outcome" accepted);
              equal_int ~expected:70 (integer "code" crash);
              equal_string ~expected:"internal" (text "outcome" crash)
          | _ -> fail "expected both completed rows"))
