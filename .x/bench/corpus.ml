type fixture = {
  name : string;
  path : string;
  release : string;
  revision : string;
  roots : string list;
  includes : string list;
}

type outcome =
  | Accepted
  | Rejected
  | Resource
  | Io
  | Internal
  | Timeout
  | Output_limit
  | Process_failure

let outcomes =
  [
    Accepted;
    Rejected;
    Resource;
    Io;
    Internal;
    Timeout;
    Output_limit;
    Process_failure;
  ]

let label = function
  | Accepted -> "accepted"
  | Rejected -> "rejected"
  | Resource -> "resource"
  | Io -> "io"
  | Internal -> "internal"
  | Timeout -> "timeout"
  | Output_limit -> "output_limit"
  | Process_failure -> "process_failure"

let manifest = ".x/fixtures/manifest.json"
let timeout = 30.
let max_output = 65536

let relative_path path =
  List.for_all
    (function "" | "." | ".." | ".git" -> false | _ -> true)
    (String.split_on_char '/' path)
  && not (String.exists (fun byte -> Char.code byte < 32 || byte = '\\') path)

let below directory path =
  path = directory || String.starts_with ~prefix:(directory ^ "/") path

let valid_name name =
  name <> ""
  && String.for_all
       (function 'a' .. 'z' | '0' .. '9' | '_' -> true | _ -> false)
       name
  && name <> "results"

let valid_revision revision =
  List.mem (String.length revision) [ 40; 64 ]
  && String.for_all
       (function '0' .. '9' | 'a' .. 'f' -> true | _ -> false)
       revision

let fixtures_from_manifest text =
  let invalid name = failwith ("invalid fixture manifest field: " ^ name) in
  let field object_ name =
    match Json.member object_ name with
    | Some value -> value
    | None -> invalid name
  in
  let string name = function Json.String value -> value | _ -> invalid name in
  let strings name = function
    | Json.Array values -> List.map (string name) values
    | _ -> invalid name
  in
  let root = Json.parse ~max_bytes:262144 text in
  if Json.integer (field root "schema") <> Some 1 then invalid "schema";
  let fixtures =
    match field root "fixtures" with
    | Json.Array (_ :: _ as entries) ->
        List.map
          (fun entry ->
            let text name = string name (field entry name) in
            let name = text "name" in
            let path = text "path" in
            let revision = text "revision" in
            let roots =
              strings "coverage_roots" (field entry "coverage_roots")
            in
            let includes =
              match Json.member entry "coverage_include" with
              | Some value -> strings "coverage_include" value
              | None -> strings "include" (field entry "include")
            in
            if not (valid_name name) then invalid "name";
            if
              (not (relative_path path))
              || not (String.starts_with ~prefix:".x/fixtures/git/" path)
            then invalid "path";
            if not (valid_revision revision) then invalid "revision";
            if roots = [] || not (List.for_all relative_path roots) then
              invalid "coverage_roots";
            if not (List.for_all relative_path includes) then
              invalid "coverage_include";
            { name; path; release = text "release"; revision; roots; includes })
          entries
    | _ -> invalid "fixtures"
  in
  let unique field =
    let values = List.map field fixtures in
    List.length (List.sort_uniq String.compare values) = List.length values
  in
  if not (unique (fun fixture -> fixture.name)) then invalid "duplicate name";
  if not (unique (fun fixture -> fixture.path)) then invalid "duplicate path";
  fixtures

let command arguments =
  let result = Exec.run ~timeout ~max_output:(4 * 1024 * 1024) arguments in
  if result.status <> Exec.Exited 0 then
    failwith
      (String.concat " " arguments ^ " failed: " ^ String.trim result.stderr);
  result.stdout

let git arguments = command ("git" :: arguments)

let nul_fields output =
  match List.rev (String.split_on_char '\000' output) with
  | "" :: fields when List.for_all (( <> ) "") fields -> List.rev fields
  | _ -> failwith "malformed NUL-delimited Git output"

let tracked_sources fixture output =
  let filename entry =
    match String.index_opt entry '\t' with
    | None -> failwith "malformed Git index entry"
    | Some delimiter -> (
        let file =
          String.sub entry (delimiter + 1) (String.length entry - delimiter - 1)
        in
        if not (Filename.check_suffix file ".agda") then None
        else
          match String.split_on_char ' ' (String.sub entry 0 delimiter) with
          | [ ("100644" | "100755"); hash; "0" ]
            when valid_revision hash && relative_path file && Utf8.valid file
                 && (not (String.contains file '\127'))
                 && List.exists (fun root -> below root file) fixture.roots ->
              let path = Filename.concat fixture.path file in
              if String.length path > 4096 then
                failwith ("source path too long: " ^ path);
              Some path
          | _ -> failwith ("invalid tracked source entry: " ^ file))
  in
  nul_fields output |> List.filter_map filename |> List.sort_uniq String.compare

let checkout fixture =
  let query arguments = git ([ "-C"; fixture.path ] @ arguments) in
  let top = String.trim (query [ "rev-parse"; "--show-toplevel" ]) in
  if Unix.realpath fixture.path <> top then
    failwith ("fixture checkout missing: " ^ fixture.path ^ "; run ./x setup");
  if String.trim (query [ "rev-parse"; "HEAD" ]) <> fixture.revision then
    failwith ("fixture revision mismatch: " ^ fixture.name);
  let index = git [ "ls-files"; "--stage"; "-z"; "--"; fixture.path ] in
  let expected =
    "160000 " ^ fixture.revision ^ " 0\t" ^ fixture.path ^ "\000"
  in
  if index <> expected then
    failwith ("fixture gitlink mismatch: " ^ fixture.name);
  if query [ "status"; "--porcelain=v1"; "-z"; "--untracked-files=all" ] <> ""
  then failwith ("fixture has changes: " ^ fixture.name);
  if
    query
      [
        "ls-files";
        "--others";
        "--ignored";
        "--exclude-standard";
        "--";
        "*.agda";
      ]
    <> ""
  then failwith ("fixture has ignored Agda sources: " ^ fixture.name)

let prepare fixtures selected =
  let dependencies =
    List.concat_map (fun fixture -> fixture.includes) selected
    |> List.map (fun path ->
           if not (Sys.file_exists path && Sys.is_directory path) then
             failwith ("missing corpus include directory: " ^ path);
           match
             List.find_opt (fun fixture -> below fixture.path path) fixtures
           with
           | Some fixture -> fixture
           | None -> failwith ("include is outside the pinned corpus: " ^ path))
  in
  let checkouts =
    List.sort_uniq
      (fun left right -> String.compare left.path right.path)
      (selected @ dependencies)
  in
  List.iter checkout checkouts;
  let plans =
    List.map
      (fun fixture ->
        let files =
          git
            ([
               "--literal-pathspecs";
               "-C";
               fixture.path;
               "ls-files";
               "--stage";
               "-z";
               "--";
             ]
            @ fixture.roots)
          |> tracked_sources fixture
        in
        if files = [] then failwith ("no tracked Agda files: " ^ fixture.name);
        let arguments =
          [ "check"; "--diagnostics"; "compact" ]
          @ List.concat_map (fun path -> [ "--include"; path ]) fixture.includes
        in
        (fixture, files, arguments))
      selected
  in
  (checkouts, plans)

let classify file (result : Exec.result) =
  match result.status with
  | Exited 0 ->
      if
        result.stderr = ""
        && String.starts_with ~prefix:("checked " ^ file ^ " (") result.stdout
      then Accepted
      else Process_failure
  | Exited 1 -> Rejected
  | Exited 3 -> Resource
  | Exited 4 -> Io
  | Exited 70 -> Internal
  | Timed_out -> Timeout
  | Exited _ | Signaled _ -> Process_failure

let digest path =
  let output = command [ "sha256sum"; "--"; path ] in
  if String.length output < 64 then failwith ("invalid digest: " ^ path);
  let sha = String.sub output 0 64 in
  if not (valid_revision sha) then failwith ("invalid digest: " ^ path);
  sha

let capture name text =
  if Utf8.valid text then [ (name, Json.string text) ]
  else
    let digits = "0123456789abcdef" in
    let hex =
      String.init
        (2 * String.length text)
        (fun index ->
          let byte = Char.code text.[index / 2] in
          digits.[if index mod 2 = 0 then byte lsr 4 else byte land 15])
    in
    [ (name, Json.null); (name ^ "_hex", Json.string hex) ]

let row file outcome status stdout stderr =
  let code, signal =
    match status with
    | Some (Exec.Exited code) -> (Json.int code, Json.null)
    | Some (Exec.Signaled signal) -> (Json.null, Json.int signal)
    | Some Exec.Timed_out | None -> (Json.null, Json.null)
  in
  Json.object_
    ([
       ("file", Json.string file);
       ("outcome", Json.string (label outcome));
       ("code", code);
       ("signal", signal);
     ]
    @ capture "stdout" stdout @ capture "stderr" stderr)

let collect executable arguments file =
  match
    Exec.run ~timeout ~max_output ((executable :: arguments) @ [ file ])
  with
  | result ->
      let outcome = classify file result in
      ( outcome,
        row file outcome (Some result.status) result.stdout result.stderr )
  | exception Failure message
    when String.equal message "Exec.run: capture limit exceeded" ->
      (Output_limit, row file Output_limit None "" message)
  | exception ((Unix.Unix_error _ | Sys_error _) as error) ->
      ( Process_failure,
        row file Process_failure None "" (Printexc.to_string error) )

(* Systhreads release the runtime while waiting for child processes. Join
   the whole batch before emitting in file order or starting another batch. *)
let batch collect items =
  let tasks = ref [] in
  Fun.protect
    ~finally:(fun () ->
      List.iter (fun (thread, _) -> Thread.join thread) !tasks)
    (fun () ->
      List.iter
        (fun item ->
          let result = ref None in
          let thread =
            Thread.create
              (fun () ->
                result :=
                  Some (try Ok (collect item) with error -> Error error))
              ()
          in
          tasks := (thread, result) :: !tasks)
        items);
  List.rev_map
    (fun (_, result) ->
      match Option.get !result with
      | Ok collected -> collected
      | Error error -> raise error)
    !tasks

let collect_fixture ~jobs executable directory (fixture, files, arguments) =
  let output = fixture.name ^ ".json" in
  let counts = Hashtbl.create (List.length outcomes) in
  List.iter (fun outcome -> Hashtbl.add counts outcome 0) outcomes;
  let count outcome = Hashtbl.find counts outcome in
  Out_channel.with_open_bin (Filename.concat directory output) (fun channel ->
      output_string channel "[\n";
      let first = ref true in
      let emit (outcome, json) =
        Hashtbl.replace counts outcome (count outcome + 1);
        if !first then first := false else output_string channel ",\n";
        output_string channel "  ";
        output_string channel (Json.render json)
      in
      let collect = collect executable arguments in
      let rec loop = function
        | [] -> ()
        | rest ->
            let rec take n chosen rest =
              match rest with
              | item :: items when n > 0 -> take (n - 1) (item :: chosen) items
              | _ -> (List.rev chosen, rest)
            in
            let items, remaining = take jobs [] rest in
            (match items with
            | [ item ] -> emit (collect item)
            | _ -> List.iter emit (batch collect items));
            loop remaining
      in
      loop files;
      output_string channel "\n]\n");
  let total = List.length files in
  let accepted = count Accepted and rejected = count Rejected in
  Printf.printf "%s: %d/%d accepted, %d rejected, %d incomplete\n%!"
    fixture.name accepted total rejected
    (total - accepted - rejected);
  let json =
    Json.object_
      ([
         ("name", Json.string fixture.name);
         ("release", Json.string fixture.release);
         ("revision", Json.string fixture.revision);
         ("roots", Json.array (List.map Json.string fixture.roots));
         ("arguments", Json.array (List.map Json.string arguments));
         ("total", Json.int total);
         ("outcomes", Json.string output);
       ]
      @ List.map
          (fun outcome -> (label outcome, Json.int (count outcome)))
          outcomes)
  in
  (json, total, accepted, total - accepted - rejected)

let default_output () =
  (try Unix.mkdir ".tools" 0o755
   with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  Filename.concat ".tools" (Printf.sprintf "corpus-%d" (Unix.getpid ()))

let date () =
  let tm = Unix.gmtime (Unix.gettimeofday ()) in
  Printf.sprintf "%04d-%02d-%02dT%02d:%02d:%02dZ" (tm.tm_year + 1900)
    (tm.tm_mon + 1) tm.tm_mday tm.tm_hour tm.tm_min tm.tm_sec

let read_manifest () =
  In_channel.with_open_bin manifest (fun channel ->
      let size = In_channel.length channel in
      if size > 262144L then failwith "fixture manifest exceeds size limit";
      In_channel.really_input_string channel (Int64.to_int size) |> Option.get)

(* Every fixture, or the one named. *)
let select fixtures = function
  | None -> fixtures
  | Some name -> (
      match List.find_opt (fun fixture -> fixture.name = name) fixtures with
      | Some fixture -> [ fixture ]
      | None -> raise (Arg.Bad ("unknown fixture: " ^ name)))

(* Replace [results.json] at once, so that a reader never sees part of it. *)
let write_results directory report =
  let temporary = Filename.concat directory "results.tmp" in
  Out_channel.with_open_bin temporary (fun channel ->
      output_string channel (Json.render report ^ "\n"));
  Unix.rename temporary (Filename.concat directory "results.json")

let run ~jobs ~fixture ~output executable =
  if jobs < 1 || jobs > 32 then raise (Arg.Bad "--jobs must be in 1–32");
  let text = read_manifest () in
  let fixtures = fixtures_from_manifest text in
  let selected = select fixtures fixture in
  let checkouts, plans = prepare fixtures selected in
  let revision () = String.trim (git [ "rev-parse"; "HEAD" ]) in
  let source_status () =
    git [ "status"; "--porcelain=v1"; "-z"; "--untracked-files=all" ]
  in
  let compiler_revision = revision () in
  let working_tree = source_status () <> "" in
  let executable_sha256 = digest executable in
  let manifest_sha256 = digest manifest in
  let date = date () in
  let host = String.trim (command [ "uname"; "-smr" ]) in
  let directory =
    match output with Some path -> path | None -> default_output ()
  in
  Unix.mkdir directory 0o755;
  let results = List.map (collect_fixture ~jobs executable directory) plans in
  List.iter checkout checkouts;
  if
    revision () <> compiler_revision
    || read_manifest () <> text
    || digest manifest <> manifest_sha256
    || digest executable <> executable_sha256
  then failwith "snapshot inputs changed while checking";
  let total, accepted, incomplete =
    List.fold_left
      (fun (t, a, i) (_, total, accepted, incomplete) ->
        (t + total, a + accepted, i + incomplete))
      (0, 0, 0) results
  in
  let summary =
    Json.object_
      [
        ("date", Json.string date);
        ("total", Json.int total);
        ("accepted", Json.int accepted);
        ("incomplete", Json.int incomplete);
      ]
  in
  let report =
    Json.object_
      [
        ("schema", Json.int 1);
        ("summary", summary);
        ("compiler_revision", Json.string compiler_revision);
        ("working_tree", Json.bool working_tree);
        ("executable_sha256", Json.string executable_sha256);
        ("manifest_sha256", Json.string manifest_sha256);
        ("profile", Json.string "dev");
        ("host", Json.string host);
        ("jobs", Json.int jobs);
        ("timeout_ms", Json.int (int_of_float (timeout *. 1000.)));
        ("max_output_bytes_per_stream", Json.int max_output);
        ("fixtures", Json.array (List.map (fun (json, _, _, _) -> json) results));
        ( "input_checkouts",
          Json.array
            (List.map
               (fun fixture ->
                 Json.object_
                   [
                     ("name", Json.string fixture.name);
                     ("revision", Json.string fixture.revision);
                   ])
               checkouts) );
      ]
  in
  write_results directory report;
  Printf.printf "corpus: %s (%d/%d accepted)\n%!" directory accepted total;
  if incomplete > 0 then
    failwith (Printf.sprintf "%d incomplete checks" incomplete)

let main executable arguments =
  let jobs = ref 8 and fixture = ref None and output = ref None in
  let options =
    [
      ( "--fixture",
        Arg.String (fun name -> fixture := Some name),
        "NAME Check one fixture" );
      ( "--jobs",
        Arg.Int (fun count -> jobs := count),
        "N Concurrent checks (1–32, default 8)" );
      ( "--output",
        Arg.String (fun path -> output := Some path),
        "DIR New directory for results" );
    ]
  in
  let argv = Array.of_list ("corpus" :: arguments) in
  Arg.parse_argv ~current:(ref 0) argv options
    (fun unknown -> raise (Arg.Bad ("unexpected argument: " ^ unknown)))
    "Usage: x corpus [--fixture NAME] [--jobs N] [--output DIR]";
  run ~jobs:!jobs ~fixture:!fixture ~output:!output executable
