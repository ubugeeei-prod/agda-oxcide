let describe, equal_string, require = Test.(describe, equal_string, require)

(* Each category under [owned/rejected] holds modules that pinned Agda 2.8.0
   rejects; [./x oracle] confirms the upstream error named in each header.
   agx must reject every module too, and its compact diagnostics are
   snapshotted per category. *)
let check ~includes executable path =
  Exec.run ~timeout:60. ~max_output:1_048_576
    ([ executable; "check"; "--diagnostics"; "compact"; "--color"; "never" ]
    @ List.concat_map (fun directory -> [ "--include"; directory ]) includes
    @ [ path ])

let reject ?(includes = []) executable path =
  let result = check ~includes executable path in
  require
    (result.status = Exec.Exited 1)
    (Printf.sprintf "%s was not rejected:\n%s%s" path result.stdout
       result.stderr);
  equal_string ~expected:"" result.stdout;
  result.stderr

let owned executable =
  describe "rejected owned fixtures" @@ fun it ->
  let root = "owned/rejected" in
  let sorted directory =
    Sys.readdir directory |> Array.to_list |> List.sort String.compare
  in
  List.iter
    (fun category ->
      it
        ("should reject every " ^ category ^ " fixture that Agda rejects")
        (fun () ->
          let directory = Filename.concat root category in
          let diagnostics =
            sorted directory
            |> List.filter (fun name -> Filename.check_suffix name ".agda")
            |> List.map (fun name ->
                   reject executable (Filename.concat directory name))
          in
          let file = ".snap/rejected_" ^ category ^ ".snap" in
          Snap.check ~file ~path:(".x/fixtures/" ^ file)
            (String.concat "" diagnostics)))
    (sorted root)

let upstream_includes root path = [ Filename.dirname path; root ]

let upstream_accept executable root path =
  describe "accepted upstream fixtures" @@ fun it ->
  it
    ("should accept " ^ Filename.basename path)
    (fun () ->
      let result =
        check ~includes:(upstream_includes root path) executable path
      in
      require
        (result.status = Exec.Exited 0
        && String.starts_with ~prefix:("checked " ^ path ^ " (") result.stdout)
        (Printf.sprintf "%s: expected acceptance, got\n%s%s" path result.stdout
           result.stderr))

let upstream_reject executable root path expected =
  describe "rejected upstream fixtures" @@ fun it ->
  it
    ("should reject " ^ Filename.basename path ^ " for its expected reason")
    (fun () ->
      let diagnostic =
        reject ~includes:(upstream_includes root path) executable path
      in
      let first_line =
        match String.index_opt diagnostic '\n' with
        | Some index -> String.sub diagnostic 0 index
        | None -> diagnostic
      in
      require
        (String.starts_with ~prefix:(path ^ ":") first_line
        && Test.contains first_line (": " ^ expected))
        (Printf.sprintf "%s: expected %S in the first diagnostic, got\n%s" path
           expected diagnostic))

let () =
  match Sys.argv with
  | [| _; executable |] -> owned (Exec.absolute executable)
  | [| _; executable; root; path |] ->
      upstream_accept (Exec.absolute executable) root path
  | [| _; executable; root; path; expected |] ->
      upstream_reject (Exec.absolute executable) root path expected
  | _ -> Test.fail "expected the checker executable and optional upstream case"
