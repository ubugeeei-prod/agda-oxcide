exception Input_limit
exception Stop of int

let usage =
  "Usage: agx <check|fmt|lint|prove> [OPTIONS] FILE...\n       agx lsp"

type workflow = Checking | Formatting | Linting | Proving

let one_line text =
  let limit = ref (min 4096 (String.length text)) in
  if !limit < String.length text then
    while !limit > 0 && Char.code text.[!limit] land 0xc0 = 0x80 do
      decr limit
    done;
  String.init !limit (fun index ->
      let byte = text.[index] in
      if Char.code byte < 32 || byte = '\x7f' then '?' else byte)

let read_channel channel limit =
  let build = Build.create ~initial_capacity:(min 4096 limit) ~limit in
  let buffer = Bytes.create (max 1 (min 65536 limit)) in
  let finished = ref false in
  while not !finished do
    let remaining = limit - Build.length build in
    let length =
      input channel buffer 0 (min (Bytes.length buffer) (remaining + 1))
    in
    if length = 0 then finished := true
    else if length > remaining then raise Input_limit
    else Build.append_bytes_slice build buffer ~start:0 ~length
  done;
  Source.of_string (Build.contents build)

let read_source path limit =
  if path = "-" then read_channel stdin limit
  else In_channel.with_open_bin path (fun channel -> read_channel channel limit)

(* Work that remains for one request, or for one file when files are checked
   on several domains. *)
type budget = { mutable steps : int; mutable bytes : int }

(* What checking one file produced: an exit status and the text for each
   stream. Immutable, so a worker domain can hand it back. *)
type outcome = { status : int; out : string; err : string }

exception Refused of int * string

let read_file path limit =
  In_channel.with_open_bin path (fun channel -> read_channel channel limit)

(* Imported modules are files below the checked file's module root or an
   include directory. Their bytes count against the same input budget. *)
let loader ~max_bytes ~includes budget path source =
  let depth =
    match Check.scan source with
    | Error _ -> 0
    | Ok tokens -> (
        match Check.parse tokens with
        | Error _ -> 0
        | Ok syntax -> (
            match Parse.header syntax with
            | Some (name, _) ->
                List.length
                  (String.split_on_char '.' (Parse.name_text tokens name))
                - 1
            | None -> 0))
  in
  let rec up directory count =
    if count = 0 then directory else up (Filename.dirname directory) (count - 1)
  in
  let directory = if path = "-" then "." else Filename.dirname path in
  let roots = up directory depth :: includes in
  fun name ->
    let relative =
      String.concat Filename.dir_sep (String.split_on_char '.' name) ^ ".agda"
    in
    List.find_map
      (fun root ->
        let candidate = Filename.concat root relative in
        if Sys.file_exists candidate then (
          let text =
            try read_file candidate (min max_bytes budget.bytes)
            with Input_limit ->
              raise
                (Refused
                   ( 3,
                     Printf.sprintf
                       "%s: resource: source byte budget exhausted\n"
                       (one_line candidate) ))
          in
          budget.bytes <- budget.bytes - Source.length text;
          Some (candidate, Source.bytes text))
        else None)
      roots

let diagnostic_outcome ?(mode = Diag.Rich) ?(color = false) display
    (diagnostic : Check.diagnostic) =
  let kind, status =
    match diagnostic.kind with
    | Check.Lexical -> ("lexical", 1)
    | Check.Syntax -> ("syntax", 1)
    | Check.Typing -> ("typing", 1)
    | Check.Resource -> ("resource", 3)
  in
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
  { status; out = ""; err }

(* Check a source that has been read. Touches nothing but its arguments, so
   it can run on any domain. *)
let check_source ~mode ~color ~max_bytes ~includes budget ~path ~display source
    =
  budget.bytes <- budget.bytes - Source.length source;
  match
    Check.run ~max_bytes ~max_steps:budget.steps ~path
      ~load:(loader ~max_bytes ~includes budget path source)
      source
  with
  | Ok result ->
      budget.steps <- Check.remaining_steps result;
      {
        status = 0;
        out =
          Printf.sprintf "checked %s (%d definitions)\n" display
            (Check.declarations result);
        err = "";
      }
  | Error diagnostic -> diagnostic_outcome ~mode ~color display diagnostic
  | exception Refused (status, err) -> { status; out = ""; err }

let check_file ~mode ~color ~max_bytes ~includes budget path =
  let display = one_line path in
  match read_file path (min max_bytes budget.bytes) with
  | source ->
      check_source ~mode ~color ~max_bytes ~includes budget ~path ~display
        source
  | exception Input_limit ->
      {
        status = 3;
        out = "";
        err =
          Printf.sprintf "%s: resource: source byte budget exhausted\n" display;
      }
  | exception Sys_error message ->
      {
        status = 4;
        out = "";
        err = Printf.sprintf "%s: io: %s\n" display (one_line message);
      }

let step_budget = 100_000_000
let byte_budget = 64 * 1024 * 1024

(* Check several files, each with a budget of its own, on up to [jobs]
   domains. The outcomes come back in the order of the files. *)
let check_files ~mode ~color ~jobs ~max_bytes ~max_steps ~includes files =
  Parallel.map ~max_workers:jobs
    (fun path ->
      check_file ~mode ~color ~max_bytes ~includes
        { steps = max_steps; bytes = byte_budget }
        path)
    files

let report ~mode ~color display diagnostic =
  let outcome = diagnostic_outcome ~mode ~color display diagnostic in
  prerr_string outcome.err;
  flush stderr;
  raise (Stop outcome.status)

let execute mode arguments =
  let max_bytes = ref (16 * 1024 * 1024) in
  let remaining_steps = ref step_budget in
  let includes = ref [] in
  let files = ref [] in
  let check_format = ref false in
  let remaining_search = ref 4096 in
  let remaining_goals = ref 64 in
  let jobs = ref 0 in
  let diagnostic_mode = ref Diag.Rich in
  let color_mode = ref "auto" in
  let nonnegative name target value =
    if value < 0 then raise (Arg.Bad (name ^ " must be nonnegative"));
    target := value
  in
  let options =
    (if mode = Proving then
       [
         ( "--max-search",
           Arg.Int (nonnegative "max-search" remaining_search),
           " Shared proof search budget" );
       ]
     else [])
    @ (if mode = Checking then
         [
           ( "--jobs",
             Arg.Int
               (fun value ->
                 if value <= 0 then raise (Arg.Bad "jobs must be positive");
                 jobs := value),
             "N Check files on up to N domains (default: all available)" );
         ]
       else [])
    @ (if mode = Formatting then
         [
           ( "--check",
             Arg.Set check_format,
             " Check formatting without writing output" );
         ]
       else [])
    @ [
        ( "--diagnostics",
          Arg.Symbol
            ( [ "rich"; "compact"; "json" ],
              function
              | "rich" -> diagnostic_mode := Rich
              | "compact" -> diagnostic_mode := Compact
              | _ -> diagnostic_mode := Json ),
          "MODE Diagnostic presentation: rich, compact, or json" );
        ( "--color",
          Arg.Symbol
            ([ "auto"; "always"; "never" ], fun mode -> color_mode := mode),
          "MODE ANSI styling for rich diagnostics" );
        ( "-",
          Arg.Unit (fun () -> files := "-" :: !files),
          " Read standard input" );
        ( "--max-bytes",
          Arg.Int (nonnegative "max-bytes" max_bytes),
          " Maximum source bytes per file" );
        ( "--include",
          Arg.String (fun directory -> includes := directory :: !includes),
          "DIR Also resolve imported modules under DIR" );
        ( "--max-steps",
          Arg.Int (nonnegative "max-steps" remaining_steps),
          " Shared typing work budget" );
      ]
  in
  Arg.parse_argv ~current:(ref 0) arguments options
    (fun file -> files := file :: !files)
    usage;
  let files = List.rev !files in
  if files = [] then raise (Arg.Bad "expected at least one file");
  if mode = Formatting && (not !check_format) && List.length files <> 1 then
    raise
      (Arg.Bad "fmt writes one file to stdout; use --check for multiple files");
  if List.length files > 1024 then
    raise (Arg.Bad "at most 1024 files per request");
  let includes = List.rev !includes in
  let max_bytes = !max_bytes in
  let diagnostic_mode = !diagnostic_mode in
  let color =
    !color_mode = "always" || (!color_mode = "auto" && Unix.isatty Unix.stderr)
  in
  let report = report ~mode:diagnostic_mode ~color in
  let budget = { steps = !remaining_steps; bytes = byte_budget } in
  let load path source = loader ~max_bytes ~includes budget path source in
  let emit outcome =
    print_string outcome.out;
    prerr_string outcome.err;
    flush stdout;
    flush stderr;
    if outcome.status <> 0 then raise (Stop outcome.status)
  in
  let jobs = if !jobs = 0 then Parallel.available () else !jobs in
  (* Several files, none of them standard input, are checked on several
     domains. Each then has the whole budget to itself; what is printed, and
     where it stops, is what checking them in turn prints. *)
  if
    mode = Checking && jobs > 1
    && List.length files > 1
    && not (List.mem "-" files)
  then (
    List.iter emit
      (check_files ~mode:diagnostic_mode ~color ~jobs ~max_bytes
         ~max_steps:budget.steps ~includes files);
    raise (Stop 0));
  List.iter
    (fun path ->
      let display = if path = "-" then "<stdin>" else one_line path in
      let source =
        try read_source path (min max_bytes budget.bytes) with
        | Input_limit ->
            Printf.eprintf "%s: resource: source byte budget exhausted\n"
              display;
            raise (Stop 3)
        | Sys_error message ->
            Printf.eprintf "%s: io: %s\n" display (one_line message);
            raise (Stop 4)
      in
      try
        match mode with
        | Checking ->
            emit
              (check_source ~mode:diagnostic_mode ~color ~max_bytes ~includes
                 budget ~path ~display source)
        | Proving -> (
            budget.bytes <- budget.bytes - Source.length source;
            match
              Prove.run ~max_bytes ~max_steps:budget.steps ~path
                ~load:(load path source) ~max_search:!remaining_search
                ~max_goals:!remaining_goals source
            with
            | Error diagnostic -> report display diagnostic
            | Ok result ->
                budget.steps <- Check.remaining_steps result.checked;
                remaining_search := result.remaining_search;
                remaining_goals :=
                  !remaining_goals - List.length result.solutions;
                let tokens = Parse.tokens (Check.syntax result.checked) in
                List.iter
                  (fun (solution : Prove.solution) ->
                    let token = Lex.token tokens solution.token in
                    Printf.printf "proof %s:%d:%d\n%s\n%!" display token.#line
                      token.#column solution.replacement)
                  result.solutions;
                if result.solutions = [] then
                  Printf.printf "no goals %s\n%!" display)
        | Formatting | Linting ->
            budget.bytes <- budget.bytes - Source.length source;
            let tokens = Lex.scan ~max_bytes source in
            (match Check.lexical_diagnostic tokens with
            | Some diagnostic -> report display diagnostic
            | None -> ());
            if mode = Formatting then
              if !check_format then (
                if Fmt.plan tokens <> [] then (
                  Printf.eprintf "%s: needs formatting\n%!" display;
                  raise (Stop 1)))
              else print_string (Fmt.render tokens)
            else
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
                  prerr_string
                    (Diag.render ~color diagnostic_mode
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
              if result.omitted <> 0 then
                Printf.eprintf "%s: %d more diagnostics omitted\n%!" display
                  result.omitted;
              if not (Lint.clean result) then raise (Stop 1)
      with
      | Refused (status, message) ->
          prerr_string message;
          raise (Stop status)
      | Lex.Resource_exhausted _ | Fmt.Resource_exhausted ->
          Printf.eprintf "%s: resource: tooling budget exhausted\n%!" display;
          raise (Stop 3))
    files

let main () =
  match Array.to_list Sys.argv with
  | [ _; "--help" ] | [ _; "-h" ] -> print_endline usage
  | [ _; "--version" ] -> print_endline "agx (development)"
  | [ _; "lsp" ] ->
      set_binary_mode_in stdin true;
      set_binary_mode_out stdout true;
      raise (Stop (Lsp.serve stdin stdout))
  | _ :: (("check" | "fmt" | "lint" | "prove") as command) :: _ ->
      let mode =
        match command with
        | "check" -> Checking
        | "fmt" -> Formatting
        | "lint" -> Linting
        | _ -> Proving
      in
      execute mode (Array.sub Sys.argv 1 (Array.length Sys.argv - 1))
  | _ -> raise (Arg.Bad usage)

let () =
  try main () with
  | Stop code -> exit code
  | Arg.Help message -> print_string message
  | Arg.Bad message ->
      prerr_endline message;
      exit 2
  | Sys_error message ->
      prerr_endline ("agx: io: " ^ one_line message);
      exit 4
  | Json_rpc.Framing_error message ->
      prerr_endline ("agx: protocol: " ^ one_line message);
      exit 2
  | error ->
      prerr_endline
        ("agx: internal error: " ^ one_line (Printexc.to_string error));
      exit 70
