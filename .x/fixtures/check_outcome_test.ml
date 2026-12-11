let describe, equal_string, require = Test.(describe, equal_string, require)

(* Each category under [owned/rejected] holds modules that pinned Agda 2.8.0
   rejects; [./x oracle] confirms the upstream error named in each header.
   agx must reject every module too, and its compact diagnostics are
   snapshotted per category. *)
let check ~includes ~options executable path =
  Exec.run ~timeout:60. ~max_output:1_048_576
    ([ executable; "check"; "--diagnostics"; "compact"; "--color"; "never" ]
    @ List.concat_map (fun directory -> [ "--include"; directory ]) includes
    @ options @ [ path ])

let reject ?(includes = []) ?(options = []) executable path =
  let result = check ~includes ~options executable path in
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
          let names =
            sorted directory
            |> List.filter (fun name -> Filename.check_suffix name ".agda")
          in
          (* [./x oracle] reads the expected error from the first line,
             dropping its last character, so the header must have exactly
             this shape. *)
          List.iter
            (fun name ->
              let path = Filename.concat directory name in
              let header = In_channel.with_open_bin path input_line in
              let prefix = "-- Pinned Agda 2.8.0 rejects this module with [" in
              let length = String.length header in
              require
                (String.starts_with ~prefix header
                && length > String.length prefix + 1
                && (header.[length - 1] = ']' || header.[length - 2] = ']'))
                (path ^ ": the first line must name the Agda error as [Name]."))
            names;
          let diagnostics =
            List.map
              (fun name -> reject executable (Filename.concat directory name))
              names
          in
          let file = ".snap/rejected_" ^ category ^ ".snap" in
          Snap.check ~file ~path:(".x/fixtures/" ^ file)
            (String.concat "" diagnostics)))
    (sorted root)

let upstream_includes root path = [ Filename.dirname path; root ]

let options = function
  | "-" -> []
  | file -> (
      match Upstream_flags.read file with
      | Ok flags -> Upstream_flags.agx flags
      | Error message -> Test.fail message)

let upstream_accept executable root path flags expected =
  describe "accepted upstream fixtures" @@ fun it ->
  it
    ("should accept " ^ Filename.basename path)
    (fun () ->
      let result =
        check
          ~includes:(upstream_includes root path)
          ~options:(options flags) executable path
      in
      require
        (result.status = Exec.Exited 0
        && String.starts_with ~prefix:("checked " ^ path ^ " (") result.stdout)
        (Printf.sprintf "%s: expected acceptance, got\n%s%s" path result.stdout
           result.stderr);
      let prefix = path ^ ":" in
      let start = String.length prefix in
      let warnings =
        String.split_on_char '\n' result.stderr
        |> List.filter_map (fun line ->
               if String.starts_with ~prefix line then
                 let header =
                   String.sub line start (String.length line - start)
                 in
                 match String.split_on_char ':' header with
                 | line :: column :: " warning" :: message :: _ ->
                     Some (line ^ ":" ^ column, message)
                 | _ -> None
               else None)
      in
      List.iter
        (fun expected ->
          let code, point =
            match String.split_on_char '@' expected with
            | [ code ] -> (code, None)
            | [ code; point ] -> (code, Some point)
            | _ -> Test.fail "expected Code or Code@line:column"
          in
          let prefix = " [" ^ code ^ "] " in
          let matches (start, message) =
            String.starts_with ~prefix message
            && Option.fold ~none:true ~some:(String.equal start) point
          in
          require
            (List.exists matches warnings)
            (Printf.sprintf
               "%s: expected agx warning %s in the selected source\n%s" path
               expected result.stderr))
        expected)

let upstream_reject executable root path flags expected =
  describe "rejected upstream fixtures" @@ fun it ->
  it
    ("should reject " ^ Filename.basename path ^ " for its expected reason")
    (fun () ->
      let diagnostic =
        reject
          ~includes:(upstream_includes root path)
          ~options:(options flags) executable path
      in
      let first_line =
        match String.index_opt diagnostic '\n' with
        | Some index -> String.sub diagnostic 0 index
        | None -> diagnostic
      in
      let matches =
        let prefix = path ^ ":" in
        if String.starts_with ~prefix:"@" expected then
          let anchored = String.sub expected 1 (String.length expected - 1) in
          let positive number =
            match int_of_string_opt number with
            | Some number -> number > 0
            | None -> false
          in
          match String.split_on_char ':' anchored with
          | line :: column :: stage :: reason
            when positive line && positive column
                 && String.trim stage <> ""
                 && List.exists (fun part -> String.trim part <> "") reason ->
              String.starts_with ~prefix:(prefix ^ anchored) first_line
          | _ -> Test.fail "expected @line:column: stage: reason"
        else
          String.starts_with ~prefix first_line
          && Test.contains first_line (": " ^ expected)
      in
      require matches
        (Printf.sprintf "%s: expected %S in the first diagnostic, got\n%s" path
           expected diagnostic))

let () =
  match Array.to_list Sys.argv with
  | [ _; executable ] -> owned (Exec.absolute executable)
  | _ :: executable :: root :: path :: flags :: "accept" :: expected ->
      upstream_accept (Exec.absolute executable) root path flags expected
  | [ _; executable; root; path; flags; "reject"; expected ] ->
      upstream_reject (Exec.absolute executable) root path flags expected
  | _ -> Test.fail "expected the checker executable and optional upstream case"
