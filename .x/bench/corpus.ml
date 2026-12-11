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

let timeout = 30.
let max_output = 65536

let below directory path =
  path = directory || String.starts_with ~prefix:(directory ^ "/") path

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

let tracked_sources (fixture : Manifest.fixture) output =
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
            when Manifest.object_id hash
                 && Manifest.relative_path file
                 && Utf8.valid file
                 && (not (String.contains file '\127'))
                 && List.exists
                      (fun root -> below root file)
                      fixture.coverage_roots ->
              let path = Filename.concat fixture.path file in
              if String.length path > 4096 then
                failwith ("source path too long: " ^ path);
              Some path
          | _ -> failwith ("invalid tracked source entry: " ^ file))
  in
  nul_fields output |> List.filter_map filename |> List.sort_uniq String.compare

let checkout (fixture : Manifest.fixture) =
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

(* Each file is checked with the options of the library file that owns it, as
   Agda checks it, unless [libraries] is off. *)
let prepare ?(libraries = true) (fixtures : Manifest.fixture list)
    (selected : Manifest.fixture list) =
  let dependencies =
    List.concat_map
      (fun (fixture : Manifest.fixture) -> fixture.coverage_includes)
      selected
    |> List.map (fun path ->
           if not (Sys.file_exists path && Sys.is_directory path) then
             failwith ("missing corpus include directory: " ^ path);
           match
             List.find_opt
               (fun (fixture : Manifest.fixture) -> below fixture.path path)
               fixtures
           with
           | Some fixture -> fixture
           | None -> failwith ("include is outside the pinned corpus: " ^ path))
  in
  let checkouts =
    List.sort_uniq
      (fun (left : Manifest.fixture) (right : Manifest.fixture) ->
        String.compare left.path right.path)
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
            @ fixture.coverage_roots)
          |> tracked_sources fixture
        in
        if files = [] then failwith ("no tracked Agda files: " ^ fixture.name);
        let arguments =
          [ "check"; "--diagnostics"; "compact" ]
          @ (if libraries then [] else [ "--no-libraries" ])
          @ List.concat_map
              (fun path -> [ "--include"; path ])
              fixture.coverage_includes
        in
        (fixture, files, arguments))
      selected
  in
  (checkouts, plans)

(* The warnings that an accepted check printed: one compact diagnostic per
   line, each at a position in the checked file. Any other text on standard
   error is not a warning. *)
let warnings file stderr =
  let lines =
    List.filter (fun line -> line <> "") (String.split_on_char '\n' stderr)
  in
  let warning line =
    String.starts_with ~prefix:(file ^ ":") line
    &&
    let rest =
      String.sub line (String.length file)
        (String.length line - String.length file)
    in
    match String.split_on_char ':' rest with
    | "" :: line :: column :: _ ->
        int_of_string_opt line <> None
        && int_of_string_opt column <> None
        && String.starts_with
             ~prefix:(":" ^ line ^ ":" ^ column ^ ": warning: ")
             rest
    | _ -> false
  in
  if List.for_all warning lines then Some lines else None

let classify file (result : Exec.result) =
  match result.status with
  | Exited 0 ->
      if
        warnings file result.stderr <> None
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
  if not (Manifest.object_id sha) then failwith ("invalid digest: " ^ path);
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

(* A row records whether the file was accepted and, separately, the warnings
   that an accepted check printed, so that they can be compared with Agda's. *)
let row file outcome status stdout stderr =
  let code, signal =
    match status with
    | Some (Exec.Exited code) -> (Json.int code, Json.null)
    | Some (Exec.Signaled signal) -> (Json.null, Json.int signal)
    | Some Exec.Timed_out | None -> (Json.null, Json.null)
  in
  let accepted = outcome = Accepted in
  let warnings =
    if accepted then Option.value (warnings file stderr) ~default:[] else []
  in
  Json.object_
    ([
       ("file", Json.string file);
       ("outcome", Json.string (label outcome));
       ("accepted", Json.bool accepted);
       ("warnings", Json.array (List.map Json.string warnings));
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

(* Collect every file, at most [jobs] at a time, and [emit] the results in
   file order. *)
let collect_in_batches ~jobs collect emit files =
  let rec take n chosen rest =
    match rest with
    | item :: items when n > 0 -> take (n - 1) (item :: chosen) items
    | _ -> (List.rev chosen, rest)
  in
  let rec loop = function
    | [] -> ()
    | rest ->
        let items, remaining = take jobs [] rest in
        (match items with
        | [ item ] -> emit (collect item)
        | _ -> List.iter emit (batch collect items));
        loop remaining
  in
  loop files

(* A fixture's entry in [results.json] and its counts. *)
type collected = {
  summary : Json.t;
  total : int;
  accepted : int;
  incomplete : int;
}

(* Accepted files that printed warnings. *)
let warned (outcome, json) =
  outcome = Accepted
  &&
  match Json.member json "warnings" with
  | Some (Json.Array (_ :: _)) -> true
  | _ -> false

let collect_fixture ~jobs executable directory
    ((fixture : Manifest.fixture), files, arguments) =
  let output = fixture.name ^ ".json" in
  let counts = Hashtbl.create (List.length outcomes) in
  List.iter (fun outcome -> Hashtbl.add counts outcome 0) outcomes;
  let count outcome = Hashtbl.find counts outcome in
  let with_warnings = ref 0 in
  Out_channel.with_open_bin (Filename.concat directory output) (fun channel ->
      output_string channel "[\n";
      let first = ref true in
      let emit (outcome, json) =
        Hashtbl.replace counts outcome (count outcome + 1);
        if warned (outcome, json) then incr with_warnings;
        if !first then first := false else output_string channel ",\n";
        output_string channel "  ";
        output_string channel (Json.render json)
      in
      collect_in_batches ~jobs (collect executable arguments) emit files;
      output_string channel "\n]\n");
  let total = List.length files in
  let accepted = count Accepted and rejected = count Rejected in
  let incomplete = total - accepted - rejected in
  Printf.printf "%s: %d/%d accepted, %d rejected, %d incomplete\n%!"
    fixture.name accepted total rejected incomplete;
  let summary =
    Json.object_
      ([
         ("name", Json.string fixture.name);
         ("release", Json.string fixture.release);
         ("revision", Json.string fixture.revision);
         ("roots", Json.array (List.map Json.string fixture.coverage_roots));
         ("arguments", Json.array (List.map Json.string arguments));
         ("total", Json.int total);
         ("outcomes", Json.string output);
         ("accepted_with_warnings", Json.int !with_warnings);
       ]
      @ List.map
          (fun outcome -> (label outcome, Json.int (count outcome)))
          outcomes)
  in
  { summary; total; accepted; incomplete }

let default_output () =
  (try Unix.mkdir ".tools" 0o755
   with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  Filename.concat ".tools" (Printf.sprintf "corpus-%d" (Unix.getpid ()))

let date () =
  let tm = Unix.gmtime (Unix.gettimeofday ()) in
  Printf.sprintf "%04d-%02d-%02dT%02d:%02d:%02dZ" (tm.tm_year + 1900)
    (tm.tm_mon + 1) tm.tm_mday tm.tm_hour tm.tm_min tm.tm_sec

(* Every fixture, or the one named. *)
let select fixtures = function
  | None -> fixtures
  | Some name -> (
      match
        List.find_opt
          (fun (fixture : Manifest.fixture) -> fixture.name = name)
          fixtures
      with
      | Some fixture -> [ fixture ]
      | None -> raise (Arg.Bad ("unknown fixture: " ^ name)))

(* Replace [results.json] at once, so that a reader never sees part of it. *)
let write_results directory report =
  let temporary = Filename.concat directory "results.tmp" in
  Out_channel.with_open_bin temporary (fun channel ->
      output_string channel (Json.render report ^ "\n"));
  Unix.rename temporary (Filename.concat directory "results.json")

(* What a snapshot depends on besides the fixture checkouts. They are observed
   before the checks and must be unchanged after them. *)
type inputs = {
  manifest : string;
  compiler_revision : string;
  working_tree : bool;
  executable_sha256 : string;
  manifest_sha256 : string;
}

let compiler_revision () = String.trim (git [ "rev-parse"; "HEAD" ])

let observe_inputs ~manifest executable =
  let compiler_revision = compiler_revision () in
  let working_tree =
    git [ "status"; "--porcelain=v1"; "-z"; "--untracked-files=all" ] <> ""
  in
  let executable_sha256 = digest executable in
  {
    manifest;
    compiler_revision;
    working_tree;
    executable_sha256;
    manifest_sha256 = digest Manifest.path;
  }

let inputs_unchanged inputs executable =
  compiler_revision () = inputs.compiler_revision
  && Manifest.read () = inputs.manifest
  && digest Manifest.path = inputs.manifest_sha256
  && digest executable = inputs.executable_sha256

(* The files checked, accepted, and left incomplete across fixtures. *)
let totals results =
  List.fold_left
    (fun (total, accepted, incomplete) collected ->
      ( total + collected.total,
        accepted + collected.accepted,
        incomplete + collected.incomplete ))
    (0, 0, 0) results

let report ~jobs ~date ~host inputs (total, accepted, incomplete) results
    (checkouts : Manifest.fixture list) =
  let summary =
    Json.object_
      [
        ("date", Json.string date);
        ("total", Json.int total);
        ("accepted", Json.int accepted);
        ("incomplete", Json.int incomplete);
      ]
  in
  let checkout (fixture : Manifest.fixture) =
    Json.object_
      [
        ("name", Json.string fixture.name);
        ("revision", Json.string fixture.revision);
      ]
  in
  Json.object_
    [
      ("schema", Json.int 1);
      ("summary", summary);
      ("compiler_revision", Json.string inputs.compiler_revision);
      ("working_tree", Json.bool inputs.working_tree);
      ("executable_sha256", Json.string inputs.executable_sha256);
      ("manifest_sha256", Json.string inputs.manifest_sha256);
      ("profile", Json.string "dev");
      ("host", Json.string host);
      ("jobs", Json.int jobs);
      ("timeout_ms", Json.int (int_of_float (timeout *. 1000.)));
      ("max_output_bytes_per_stream", Json.int max_output);
      ("fixtures", Json.array (List.map (fun { summary; _ } -> summary) results));
      ("input_checkouts", Json.array (List.map checkout checkouts));
    ]

let run ?libraries ~jobs ~fixture ~output executable =
  if jobs < 1 || jobs > 32 then raise (Arg.Bad "--jobs must be in 1–32");
  let manifest = Manifest.read () in
  let fixtures =
    match Manifest.parse manifest with
    | Ok fixtures -> fixtures
    | Error message -> failwith message
  in
  let selected = select fixtures fixture in
  let checkouts, plans = prepare ?libraries fixtures selected in
  let inputs = observe_inputs ~manifest executable in
  let date = date () in
  let host = String.trim (command [ "uname"; "-smr" ]) in
  let directory =
    match output with Some path -> path | None -> default_output ()
  in
  Unix.mkdir directory 0o755;
  let results = List.map (collect_fixture ~jobs executable directory) plans in
  List.iter checkout checkouts;
  if not (inputs_unchanged inputs executable) then
    failwith "snapshot inputs changed while checking";
  let ((total, accepted, incomplete) as totals) = totals results in
  write_results directory
    (report ~jobs ~date ~host inputs totals results checkouts);
  Printf.printf "corpus: %s (%d/%d accepted)\n%!" directory accepted total;
  if incomplete > 0 then
    failwith (Printf.sprintf "%d incomplete checks" incomplete)

let main executable arguments =
  let jobs = ref 8 and fixture = ref None and output = ref None in
  let libraries = ref true in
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
      ( "--no-libraries",
        Arg.Clear libraries,
        " Check without the options of the files' .agda-lib libraries" );
    ]
  in
  let argv = Array.of_list ("corpus" :: arguments) in
  Arg.parse_argv ~current:(ref 0) argv options
    (fun unknown -> raise (Arg.Bad ("unexpected argument: " ^ unknown)))
    "Usage: x corpus [--fixture NAME] [--jobs N] [--output DIR] \
     [--no-libraries]";
  run ~libraries:!libraries ~jobs:!jobs ~fixture:!fixture ~output:!output
    executable
