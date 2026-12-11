let ( let* ) = Result.bind
let ( let+ ) result f = Result.map f result

let usage =
  "Usage: agx <check|fmt|lint|prove> [OPTIONS] FILE...\n\
  \       agx run [OPTIONS] FILE\n\
  \       agx build object [OPTIONS] FILE\n\
  \       agx build [OPTIONS] -o OUTPUT FILE\n\
  \       agx dump <lossless|hir|clif> [OPTIONS] FILE\n\
  \       agx lsp [--include DIR]..."

let dump_usage =
  "Usage: agx dump <lossless|hir|clif> [OPTIONS] FILE\n\n\
   Print a human-readable dump for inspection and snapshot review.\n\
   CLIF lowers the checked module's top-level main."

let run_usage =
  "Usage: agx run [OPTIONS] FILE\n\n\
   Execute the checked module's top-level Bool or Nat main and print its \
   result."

let object_usage =
  "Usage: agx build object [OPTIONS] FILE\n\n\
   Emit a host object for the checked module's top-level Bool or Nat main.\n\
   Write the object bytes to standard output."

let build_usage =
  "Usage: agx build [OPTIONS] -o OUTPUT FILE\n\
   Link a standalone executable for a checked Bool or Nat main using host cc."

type dump = Lossless | Hir | Clif
type dump_request = { stage : dump; max_dump_bytes : int }

type command_kind =
  | Checking
  | Formatting
  | Linting
  | Proving
  | Running
  | Building_object
  | Building
  | Dumping of dump

type input_files = { first : string; rest : string list }

type command =
  | Check of { files : input_files; jobs : int option }
  | Format of string
  | Check_format of input_files
  | Lint of input_files
  | Prove of { files : input_files; max_search : int }
  | Run of string
  | Build_object of string
  | Build of { file : string; output : string }
  | Dump of dump_request * string

type color = Auto | Always | Never

type request = {
  command : command;
  max_bytes : int;
  max_steps : int;
  includes : string list;
  diagnostic_mode : Diag.mode;
  color : color;
}

let one_line text =
  let limit = ref (min 4096 (String.length text)) in
  if !limit < String.length text then
    while !limit > 0 && Char.code text.[!limit] land 0xc0 = 0x80 do
      decr limit
    done;
  String.init !limit (fun index ->
      let byte = text.[index] in
      if Char.code byte < 32 || byte = '\x7f' then '?' else byte)

(* Work that remains for one request, or for one file when files are checked
   on several domains. *)
type budget = { mutable steps : int; mutable bytes : int }

type failure =
  | Source_limit of string
  | Io_failure of string * string
  | Diagnostic of {
      display : string;
      diagnostic : Check.diagnostic;
      recovered_output : string;
    }
  | Tooling_limit of string
  | Native_rejection of string * string
  | Needs_formatting of string
  | Lint_findings
  | Usage of string
  | Protocol of string
  | Internal of string

let read_failure display = function
  | Cli_io.Input_limit -> Source_limit display
  | Cli_io.Io_error message -> Io_failure (display, message)

let diagnostic_failure ?(recovered_output = "") display diagnostic =
  Diagnostic { display; diagnostic; recovered_output }

let diagnostic_without_span kind message : Check.diagnostic =
  {
    kind;
    source = None;
    file = None;
    start = 0;
    length = 0;
    line = 1;
    column = 1;
    message;
  }

let resource_failure display message =
  diagnostic_failure display (diagnostic_without_span Check.Resource message)

let with_source ~read_source ~max_bytes budget path use =
  let display = if path = "-" then "<stdin>" else one_line path in
  let input = if path = "-" then Cli_io.Stdin else Cli_io.File path in
  let* source =
    read_source input ~limit:(min max_bytes budget.bytes)
    |> Result.map_error (read_failure display)
  in
  budget.bytes <- budget.bytes - Source.length source;
  use ~display source

(* Imported modules are files below the checked file's module root or an
   include directory. Their bytes count against the same input budget. *)
let loader ~read_import ~max_bytes ~includes budget path syntax =
  let roots = Check.import_roots ~path ~includes syntax in
  Check.resolve_import ~roots ~read:(fun candidate ->
      match read_import candidate ~limit:(min max_bytes budget.bytes) with
      | Ok None -> Check.Missing
      | Ok (Some text) ->
          budget.bytes <- budget.bytes - Source.length text;
          Check.Loaded (candidate, text)
      | Error Cli_io.Input_limit -> Check.Refused (Import_limit candidate)
      | Error (Cli_io.Io_error message) -> Check.Refused (Import_read message))

let render_source_diagnostic ~mode ~color ~kind ~status display
    (diagnostic : Check.diagnostic) =
  let display =
    match diagnostic.file with Some file -> one_line file | None -> display
  in
  let span =
    Diag.span ?source:diagnostic.source ~path:display ~start:diagnostic.start
      ~length:diagnostic.length ~line:diagnostic.line ~column:diagnostic.column
      ()
  in
  let diagnosis =
    {
      Diag.severity = Error;
      code = kind;
      message = diagnostic.message;
      primary = { span; message = "" };
      related = [];
      notes = [];
      fixes = [];
    }
  in
  let err =
    try Diag.render ~color mode diagnosis
    with Diag.Resource_exhausted ->
      Diag.render ~color mode
        {
          diagnosis with
          message = one_line diagnostic.message ^ "…";
          notes = [ "Diagnostic text was truncated to the output budget." ];
        }
  in
  (status, err)

let render_diagnostic ~mode ~color display (diagnostic : Check.diagnostic) =
  let render ~kind ~status =
    render_source_diagnostic ~mode ~color ~kind ~status display diagnostic
  in
  match diagnostic.kind with
  | Check.Lexical -> render ~kind:"lexical" ~status:1
  | Check.Syntax -> render ~kind:"syntax" ~status:1
  | Check.Typing -> render ~kind:"typing" ~status:1
  | Check.Resource -> render ~kind:"resource" ~status:3
  | Check.Import_error (Import_limit path) ->
      ( 3,
        Printf.sprintf "%s: resource: source byte budget exhausted\n"
          (one_line path) )
  | Check.Import_error (Import_read message) ->
      (4, "agx: io: " ^ one_line message ^ "\n")

let with_parsed_source ~read_import ~max_bytes ~includes budget ~path ~display
    source run =
  let* syntax =
    Result.bind (Check.scan ~max_bytes source) Check.parse
    |> Result.map_error (diagnostic_failure display)
  in
  let load = loader ~read_import ~max_bytes ~includes budget path syntax in
  Result.map_error (diagnostic_failure display) (run ~load syntax)

(* Speculative validation uses the real loader and allowance. A fresh retry
   replays the prefix of requests it has in common with validation. *)
let speculate_imports budget load () =
  let initial = budget.bytes in
  let recorded = ref [] in
  let count = ref 0 in
  let probe name =
    let reply = load name in
    if !count < 256 then (
      incr count;
      recorded := (name, budget.bytes, reply) :: !recorded);
    reply
  in
  let rewind () =
    budget.bytes <- initial;
    let remaining = ref (List.rev !recorded) in
    fun name ->
      match !remaining with
      | (seen, bytes, reply) :: rest when String.equal seen name ->
          remaining := rest;
          budget.bytes <- bytes;
          reply
      | _ ->
          remaining := [];
          load name
  in
  (probe, rewind)

type import_cache =
  | Concurrent of Check.import_cache
  | Sequential of Check.serial_import_cache

let check_source ?cache ~read_import ~max_bytes ~includes budget ~path ~display
    source =
  with_parsed_source ~read_import ~max_bytes ~includes budget ~path ~display
    source (fun ~load syntax ->
      match cache with
      | None -> Check.from_syntax ~max_steps:budget.steps ~path ~load syntax
      | Some (Concurrent cache) ->
          Check.from_syntax_cached cache ~max_steps:budget.steps ~path ~load
            ~speculate:(speculate_imports budget load)
            syntax
      | Some (Sequential cache) ->
          Check.from_syntax_serial cache ~max_steps:budget.steps ~path ~load
            ~speculate:(speculate_imports budget load)
            syntax)

let check_summary budget display result =
  budget.steps <- Check.remaining_steps result;
  Printf.sprintf "checked %s (%d definitions)\n" display
    (Check.declarations result)

let check_file ~cache ~reader ~max_bytes ~includes budget path =
  with_source ~read_source:reader.Cli_io.read ~max_bytes budget path
    (fun ~display source ->
      let read_import path ~limit = reader.read (Cli_io.Import path) ~limit in
      let+ result =
        check_source ~cache:(Concurrent cache) ~read_import ~max_bytes ~includes
          budget ~path ~display source
      in
      check_summary budget display result)

let step_budget = 100_000_000
let byte_budget = 64 * 1024 * 1024

let write_stdout text =
  Cli_io.write Cli_io.Stdout text;
  Cli_io.flush Cli_io.Stdout

let publish_stdout text =
  write_stdout text;
  Ok ()

type report = { status : int; out : string; err : string }

let format_failure ~mode ~color failure =
  let report status err = { status; out = ""; err } in
  match failure with
  | Source_limit display ->
      report 3
        (Printf.sprintf "%s: resource: source byte budget exhausted\n" display)
  | Io_failure (display, message) ->
      report 4 (Printf.sprintf "%s: io: %s\n" display (one_line message))
  | Diagnostic { display; diagnostic; recovered_output } ->
      let status, err = render_diagnostic ~mode ~color display diagnostic in
      { status; out = recovered_output; err }
  | Tooling_limit display ->
      report 3
        (Printf.sprintf "%s: resource: tooling budget exhausted\n" display)
  | Native_rejection (display, message) ->
      let _, err =
        render_source_diagnostic ~mode ~color ~kind:"native" ~status:1 display
          (diagnostic_without_span Check.Typing message)
      in
      report 1 err
  | Needs_formatting display ->
      report 1 (Printf.sprintf "%s: needs formatting\n" display)
  | Lint_findings -> report 1 ""
  | Usage message -> report 2 (message ^ "\n")
  | Protocol message -> report 2 ("agx: protocol: " ^ one_line message ^ "\n")
  | Internal message ->
      report 70 ("agx: internal error: " ^ one_line message ^ "\n")

let write_failure { status; out; err } =
  if out <> "" then write_stdout out;
  if err <> "" then (
    Cli_io.write Cli_io.Stderr err;
    Cli_io.flush Cli_io.Stderr);
  status

(* Keep source and budget ownership on each worker. Return bounded diagnostic
   text and publish the results in input order on the calling domain. *)
let check_files ~reader ~mode ~color ~jobs ~max_bytes ~max_steps ~includes files
    =
  let cache = Check.import_cache () in
  Parallel.map ~max_workers:jobs
    (fun path ->
      check_file ~cache ~reader ~max_bytes ~includes
        { steps = max_steps; bytes = byte_budget }
        path
      |> Result.map_error (format_failure ~mode ~color))
    files

let rec process_files process = function
  | [] -> Ok ()
  | file :: rest -> (
      match process file with
      | Ok () -> process_files process rest
      | Error _ as failure -> failure)

let dump_byte_limit = 1024 * 1024
let object_byte_limit = 1024 * 1024

let native_entry checked path =
  let syntax = Check.syntax checked in
  let module_name =
    match Parse.header syntax with
    | Some (name, _) -> Parse.name_text (Parse.tokens syntax) name
    | None -> Filename.remove_extension (Filename.basename path)
  in
  let name = module_name ^ ".main" in
  let rec find id =
    if id < Check.Hir.first_definition then None
    else if String.equal (Check.Hir.global_name checked id) name then Some id
    else find (id - 1)
  in
  find (Check.Hir.global_count checked - 1)

let with_native_entry ~path ~display ~check source use =
  let* checked = check source in
  let* entry =
    match native_entry checked path with
    | Some entry -> Ok entry
    | None -> Error (Native_rejection (display, "expected a top-level main"))
  in
  use checked ~entry
  |> Result.map_error (function
       | Lower.Limit reason -> resource_failure display reason
       | Lower.Unsupported reason ->
           Native_rejection (display, "cannot lower main: " ^ reason)
       | Lower.Backend_error reason -> Internal reason)

let native_value_text = function
  | Lower.Bool true -> "true\n"
  | Lower.Bool false -> "false\n"
  | Lower.Nat value -> string_of_int value ^ "\n"

let dump_ir ~path ~display ~max_bytes ~check { stage; max_dump_bytes } source =
  let dump_resource message = Error (resource_failure display message) in
  match stage with
  | Lossless -> (
      let tokens = Lex.scan ~max_bytes source in
      try
        match Check.parse tokens with
        | Ok parsed ->
            Ok (Lossless_dump.render ~max_bytes:max_dump_bytes parsed)
        | Error failure ->
            let recovered_output =
              if failure.kind = Check.Resource then ""
              else Lossless_dump.render_tokens ~max_bytes:max_dump_bytes tokens
            in
            Error (diagnostic_failure ~recovered_output display failure)
      with Lossless_dump.Resource_exhausted _ ->
        dump_resource "lossless dump budget exhausted")
  | Hir -> (
      let* checked = check source in
      match Hir_dump.render ~max_bytes:max_dump_bytes checked with
      | Ok text -> Ok text
      | Error error -> dump_resource (Hir_dump.error_message error))
  | Clif ->
      with_native_entry ~path ~display ~check source
        (Clif_dump.render ~max_bytes:max_dump_bytes)

let lint_source ~mode ~color ~display ~source tokens =
  let result = Lint.inspect tokens in
  List.iter
    (fun (diagnostic : Lint.diagnostic) ->
      let span =
        Diag.span ~source ~path:display ~start:diagnostic.start
          ~length:diagnostic.length ~line:diagnostic.line
          ~column:diagnostic.column ()
      in
      let fixes =
        match diagnostic.fix with
        | None -> []
        | Some edit ->
            let span =
              Diag.span ~source ~path:display ~start:edit.start
                ~length:edit.removed ~line:diagnostic.line
                ~column:diagnostic.column ()
            in
            [
              {
                Diag.span;
                replacement = edit.inserted;
                message = "apply the formatting fix";
              };
            ]
      in
      Cli_io.write Cli_io.Stderr
        (Diag.render ~color mode
           {
             severity = Warning;
             code = "lint";
             message = diagnostic.message;
             primary = { span; message = "" };
             related = [];
             notes = [];
             fixes;
           }))
    result.diagnostics;
  if result.omitted <> 0 then (
    Cli_io.write Cli_io.Stderr
      (Printf.sprintf "%s: %d more diagnostics omitted\n" display result.omitted);
    Cli_io.flush Cli_io.Stderr);
  if Lint.clean result then Ok () else Error Lint_findings

(* Option values collected while [Arg] scans one command line. *)
type settings = {
  mutable max_bytes : int;
  mutable max_steps : int;
  mutable includes : string list;
  mutable files : string list;
  mutable check_format : bool;
  mutable max_search : int;
  mutable jobs : int option;
  mutable max_dump_bytes : int;
  mutable output : string option;
  mutable diagnostic_mode : Diag.mode;
  mutable color : color;
}

let default_settings () =
  {
    max_bytes = 16 * 1024 * 1024;
    max_steps = step_budget;
    includes = [];
    files = [];
    check_format = false;
    max_search = 4096;
    jobs = None;
    max_dump_bytes = dump_byte_limit;
    output = None;
    diagnostic_mode = Diag.Rich;
    color = Auto;
  }

let nonnegative name set value =
  if value < 0 then raise (Arg.Bad (name ^ " must be nonnegative"));
  set value

let mode_options settings = function
  | Proving ->
      [
        ( "--max-search",
          Arg.Int
            (nonnegative "max-search" (fun value ->
                 settings.max_search <- value)),
          " Shared proof search budget" );
      ]
  | Checking ->
      [
        ( "--jobs",
          Arg.Int
            (fun value ->
              if value <= 0 then raise (Arg.Bad "jobs must be positive");
              settings.jobs <- Some value),
          "N Check files on up to N domains (default: all available)" );
      ]
  | Formatting ->
      [
        ( "--check",
          Arg.Unit (fun () -> settings.check_format <- true),
          " Check formatting without writing output" );
      ]
  | Building ->
      [
        ( "-o",
          Arg.String (fun path -> settings.output <- Some path),
          "PATH New executable" );
      ]
  | Dumping _ ->
      [
        ( "--max-dump-bytes",
          Arg.Int
            (fun value ->
              if value < 1 || value > dump_byte_limit then
                raise (Arg.Bad "--max-dump-bytes must be between 1 and 1048576");
              settings.max_dump_bytes <- value),
          "N Maximum dump bytes (up to 1 MiB)" );
      ]
  | Linting | Running | Building_object -> []

let common_options settings =
  [
    ( "--diagnostics",
      Arg.Symbol
        ( [ "rich"; "compact"; "json" ],
          function
          | "rich" -> settings.diagnostic_mode <- Rich
          | "compact" -> settings.diagnostic_mode <- Compact
          | _ -> settings.diagnostic_mode <- Json ),
      "MODE Diagnostic presentation: rich, compact, or json" );
    ( "--color",
      Arg.Symbol
        ( [ "auto"; "always"; "never" ],
          function
          | "always" -> settings.color <- Always
          | "never" -> settings.color <- Never
          | _ -> settings.color <- Auto ),
      "MODE ANSI styling for rich diagnostics" );
    ( "-",
      Arg.Unit (fun () -> settings.files <- "-" :: settings.files),
      " Read standard input" );
    ( "--max-bytes",
      Arg.Int
        (nonnegative "max-bytes" (fun value -> settings.max_bytes <- value)),
      " Maximum source bytes per file" );
    ( "--include",
      Arg.String
        (fun directory -> settings.includes <- directory :: settings.includes),
      "DIR Also resolve imported modules under DIR" );
    ( "--max-steps",
      Arg.Int
        (nonnegative "max-steps" (fun value -> settings.max_steps <- value)),
      " Shared typing work budget" );
  ]

let mode_usage = function
  | Dumping _ -> dump_usage
  | Running -> run_usage
  | Building_object -> object_usage
  | Building -> build_usage
  | Checking | Formatting | Linting | Proving -> usage

let input_files settings =
  match List.rev settings.files with
  | [] -> raise (Arg.Bad "expected at least one file")
  | first :: rest -> { first; rest }

let mode_command mode settings files =
  let single_file message =
    match files.rest with
    | [] -> files.first
    | _ :: _ -> raise (Arg.Bad message)
  in
  match mode with
  | Checking -> Check { files; jobs = settings.jobs }
  | Formatting when settings.check_format -> Check_format files
  | Formatting ->
      Format
        (single_file
           "fmt writes one file to stdout; use --check for multiple files")
  | Linting -> Lint files
  | Proving -> Prove { files; max_search = settings.max_search }
  | Running -> Run (single_file "run expects exactly one file")
  | Building_object ->
      Build_object (single_file "build object expects exactly one file")
  | Building ->
      let file = single_file "build expects exactly one file" in
      let output =
        match settings.output with
        | Some path when path <> "" && path <> "-" -> path
        | _ -> raise (Arg.Bad "build requires -o OUTPUT")
      in
      Build { file; output }
  | Dumping stage ->
      Dump
        ( { stage; max_dump_bytes = settings.max_dump_bytes },
          single_file "dump expects exactly one file" )

let parse_request mode arguments =
  let settings = default_settings () in
  Arg.parse_argv ~current:(ref 0) arguments
    (mode_options settings mode @ common_options settings)
    (fun file -> settings.files <- file :: settings.files)
    (mode_usage mode);
  let files = input_files settings in
  let command = mode_command mode settings files in
  if List.length files.rest >= 1024 then
    raise (Arg.Bad "at most 1024 files per request");
  {
    command;
    max_bytes = settings.max_bytes;
    max_steps = settings.max_steps;
    includes = List.rev settings.includes;
    diagnostic_mode = settings.diagnostic_mode;
    color = settings.color;
  }

let execute ~reader
    { command; max_bytes; max_steps; includes; diagnostic_mode; color } =
  let color =
    match color with
    | Auto -> Cli_io.stderr_is_terminal ()
    | Always -> true
    | Never -> false
  in
  let budget = { steps = max_steps; bytes = byte_budget } in
  let read_import path ~limit = Cli_io.read (Cli_io.Import path) ~limit in
  let check ~path ~display =
    check_source ~read_import ~max_bytes ~includes budget ~path ~display
  in
  let process run path =
    with_source ~read_source:Cli_io.read ~max_bytes budget path
      (fun ~display source ->
        try run ~path ~display source
        with Lex.Resource_exhausted _ | Fmt.Resource_exhausted ->
          Error (Tooling_limit display))
  in
  let process_inputs run { first; rest } =
    let process = process run in
    let* () = process first in
    process_files process rest
  in
  let scan ~display source =
    let tokens = Lex.scan ~max_bytes source in
    match Check.lexical_diagnostic tokens with
    | None -> Ok tokens
    | Some diagnostic -> Error (diagnostic_failure display diagnostic)
  in
  let format ~check ~path:_ ~display source =
    let* tokens = scan ~display source in
    if check then
      if Fmt.plan tokens = [] then Ok () else Error (Needs_formatting display)
    else (
      Cli_io.write Cli_io.Stdout (Fmt.render tokens);
      Ok ())
  in
  let finish result =
    match result with
    | Ok () -> 0
    | Error failure ->
        write_failure (format_failure ~mode:diagnostic_mode ~color failure)
  in
  let process_native ~produce ~publish file =
    process
      (fun ~path ~display source ->
        let* output =
          with_native_entry ~path ~display ~check:(check ~path ~display) source
            (fun checked ~entry ->
              let* program = Lower.lower checked ~entry in
              produce program)
        in
        publish output)
      file
    |> finish
  in
  match command with
  | Check { files; jobs } ->
      let jobs =
        match jobs with Some value -> value | None -> Parallel.available ()
      in
      if
        jobs > 1 && files.rest <> [] && files.first <> "-"
        && not (List.mem "-" files.rest)
      then
        let results =
          check_files ~reader ~mode:diagnostic_mode ~color ~jobs ~max_bytes
            ~max_steps ~includes
            (files.first :: files.rest)
        in
        match process_files (Result.map write_stdout) results with
        | Ok () -> 0
        | Error failure -> write_failure failure
      else
        let cache =
          (* An import's checked image can first help its third use. *)
          match files.rest with
          | [] | [ _ ] -> None
          | _ -> Some (Sequential (Check.serial_import_cache ()))
        in
        process_inputs
          (fun ~path ~display source ->
            let+ checked =
              check_source ?cache ~read_import ~max_bytes ~includes budget ~path
                ~display source
            in
            write_stdout (check_summary budget display checked))
          files
        |> finish
  | Format file -> process (format ~check:false) file |> finish
  | Check_format files -> process_inputs (format ~check:true) files |> finish
  | Lint files ->
      process_inputs
        (fun ~path:_ ~display source ->
          let* tokens = scan ~display source in
          lint_source ~mode:diagnostic_mode ~color ~display ~source tokens)
        files
      |> finish
  | Prove { files; max_search } ->
      let remaining_search = ref max_search in
      let remaining_goals = ref 64 in
      process_inputs
        (fun ~path ~display source ->
          let+ result =
            with_parsed_source ~read_import ~max_bytes ~includes budget ~path
              ~display source (fun ~load syntax ->
                Prove.from_syntax ~max_steps:budget.steps ~path ~load
                  ~max_search:!remaining_search ~max_goals:!remaining_goals
                  syntax)
          in
          budget.steps <- Check.remaining_steps result.checked;
          remaining_search := result.remaining_search;
          remaining_goals := !remaining_goals - List.length result.solutions;
          let tokens = Parse.tokens (Check.syntax result.checked) in
          List.iter
            (fun (solution : Prove.solution) ->
              let token = Lex.token tokens solution.token in
              write_stdout
                (Printf.sprintf "proof %s:%d:%d\n%s\n" display token.#line
                   token.#column solution.replacement))
            result.solutions;
          if result.solutions = [] then
            write_stdout (Printf.sprintf "no goals %s\n" display))
        files
      |> finish
  | Run file ->
      process_native ~produce:Lower.run
        ~publish:(fun value -> publish_stdout (native_value_text value))
        file
  | Build_object file ->
      process_native
        ~produce:(Lower.object_code ~max_bytes:object_byte_limit)
        ~publish:publish_stdout file
  | Build { file; output } ->
      process_native
        ~produce:(Lower.object_file ~max_bytes:object_byte_limit)
        ~publish:(fun object_file ->
          Cli_io.link ~output object_file
          |> Result.map_error (fun message ->
                 Io_failure (one_line output, message)))
        file
  | Dump (request, file) ->
      process
        (fun ~path ~display source ->
          let+ text =
            dump_ir ~path ~display ~max_bytes ~check:(check ~path ~display)
              request source
          in
          write_stdout text)
        file
      |> finish

let main ~reader arguments =
  let print_line text =
    write_stdout (text ^ "\n");
    0
  in
  match Array.to_list arguments with
  | [ _; "--help" ] | [ _; "-h" ] -> print_line usage
  | [ _; "--version" ] -> print_line "agx (development)"
  | _ :: "build" :: "object" :: _ ->
      Cli_io.use_binary_streams ();
      parse_request Building_object
        (Array.sub arguments 2 (Array.length arguments - 2))
      |> execute ~reader
  | [ _; "build"; ("--help" | "-h") ] ->
      print_line (build_usage ^ "\n\n" ^ object_usage)
  | _ :: (("run" | "build") as command) :: _ ->
      Cli_io.use_binary_streams ();
      let mode = if command = "run" then Running else Building in
      parse_request mode (Array.sub arguments 1 (Array.length arguments - 1))
      |> execute ~reader
  | [ _; "dump"; ("--help" | "-h") ] -> print_line dump_usage
  | _ :: "dump" :: (("lossless" | "hir" | "clif") as stage) :: _ ->
      Cli_io.use_binary_streams ();
      let stage =
        match stage with "lossless" -> Lossless | "hir" -> Hir | _ -> Clif
      in
      parse_request (Dumping stage)
        (Array.sub arguments 2 (Array.length arguments - 2))
      |> execute ~reader
  | _ :: "lsp" :: _ ->
      let includes = ref [] in
      let add_include directory =
        if directory = "" || List.length !includes = 64 then
          raise (Arg.Bad "lsp expects up to 64 nonempty include directories");
        includes := directory :: !includes
      in
      Arg.parse_argv ~current:(ref 0)
        (Array.sub arguments 1 (Array.length arguments - 1))
        [
          ( "--include",
            Arg.String add_include,
            "DIR Resolve imported modules under DIR" );
        ]
        (fun _ -> raise (Arg.Bad "lsp expects options only"))
        "Usage: agx lsp [--include DIR]...";
      Cli_io.use_binary_streams ();
      Cli_io.serve_lsp (List.rev !includes)
  | _ :: (("check" | "fmt" | "lint" | "prove") as command) :: _ ->
      let mode =
        match command with
        | "check" -> Checking
        | "fmt" -> Formatting
        | "lint" -> Linting
        | _ -> Proving
      in
      parse_request mode (Array.sub arguments 1 (Array.length arguments - 1))
      |> execute ~reader
  | _ -> raise (Arg.Bad usage)

let run ~reader ~console arguments =
  Cli_io.handle ~reader ~console (fun () ->
      let result =
        match main ~reader arguments with
        | status -> Ok status
        | exception Arg.Help message ->
            Cli_io.write Cli_io.Stdout message;
            Ok 0
        | exception Arg.Bad message -> Error (Usage message)
        | exception Sys_error message -> Error (Io_failure ("agx", message))
        | exception Json_rpc.Framing_error message -> Error (Protocol message)
        | exception error -> Error (Internal (Printexc.to_string error))
      in
      match result with
      | Ok status -> status
      | Error failure ->
          write_failure (format_failure ~mode:Diag.Rich ~color:false failure))
