exception Invalid of string

let fail message = raise (Invalid message)
let checked check = try Ok (check ()) with Invalid message -> Error message

(* Dune files and dependency reports are read with the owned reader. A
   report that cannot be read fails the check: it is never treated as empty. *)
let parse_sexp ~what read text =
  try read text with
  | Sexp.Error { position; message } ->
      fail (Printf.sprintf "%s: %s at byte %d" what message position)
  | Sexp.Resource_exhausted -> fail (what ^ ": too deep or too large to read")

(* Libraries that ship with the compiler. Nothing else may come from outside
   the repository. *)
let bundled name = List.mem name [ "unix"; "runtime_events"; "threads.posix" ]

(* Pinned packages that tests alone may use; see
   .x/decisions/0107_test_only_dependencies.md. *)
let test_only name = List.mem name [ "qcheck-core" ]

(* The compiler's own parser is used by development tools that read OCaml. *)
let development_only name = name = "compiler-libs.common"

let under directory path =
  path = directory || String.starts_with ~prefix:(directory ^ "/") path

let development_path path =
  (not (List.mem ".." (String.split_on_char '/' path)))
  && List.exists
       (fun directory -> under directory path)
       [
         ".x";
         "lib/test";
         "lib/mutate";
         "lib/mirror";
         "lib/cover";
         "lib/bench";
         "lib/exec";
         "lib/snap";
       ]

let library_direction ~from ~dependency =
  let development = development_path from in
  let development_dependency = development_path dependency in
  (development || not development_dependency)
  && ((not (under "lib" from))
     || under "lib" dependency
     || (development && development_dependency))

(* A library that a [dune] file of the workspace declares, by its public name
   when it has one. *)
type library = {
  dune : string;
  name : string;
  public : bool;
  fields : Sexp.t list;
}

type t = library list

let field key fields =
  let open Sexp in
  List.find_map
    (function
      | Group [ Atom label; Atom value ] when label = key -> Some value
      | _ -> None)
    fields

let library_declarations ~read paths =
  let open Sexp in
  let rec collect dune declarations = function
    | Group (Atom "library" :: fields) -> (
        let add ~public name = { dune; name; public; fields } :: declarations in
        match field "public_name" fields with
        | Some name -> add ~public:true name
        | None ->
            Option.fold ~none:declarations ~some:(add ~public:false)
              (field "name" fields))
    | Group children -> List.fold_left (collect dune) declarations children
    | Atom _ -> declarations
  in
  List.fold_left
    (fun declarations path ->
      let forms = parse_sexp ~what:path Sexp.parse_many (read path) in
      List.fold_left (collect path) declarations forms)
    [] paths

(* Dune reports same-directory private libraries as external dependencies.
   Resolve those names only in the directory that declares them. *)
let owned_library declarations ~test directory name =
  List.exists
    (fun library ->
      let dependency = Filename.dirname library.dune in
      library.name = name
      && (library.public || directory = dependency)
      && (test || library_direction ~from:directory ~dependency))
    declarations

let permitted declarations ~test directory name =
  bundled name
  || owned_library declarations ~test directory name
  || (test && test_only name)
  || (development_path directory && development_only name)

(* Check the [libraries] field of every declared library. *)
let check_declared_dependencies declarations =
  let open Sexp in
  let check { dune; name; fields; _ } =
    let directory = Filename.dirname dune in
    let dependency = function
      | Atom dependency
        when permitted declarations ~test:false directory dependency ->
          ()
      | Atom dependency ->
          fail
            (Printf.sprintf "forbidden library direction: %s -> %s (%s)" name
               dependency dune)
      | _ -> fail ("unsupported library dependency form: " ^ dune)
    in
    List.iter
      (function
        | Group (Atom "libraries" :: dependencies) ->
            List.iter dependency dependencies
        | _ -> ())
      fields
  in
  List.iter check declarations

let check_libraries ~read paths =
  checked (fun () ->
      let declarations = library_declarations ~read paths in
      check_declared_dependencies declarations;
      declarations)

(* Check every dependency of Dune's report, including those of tests and
   executables, and return the number of dependency declarations seen. *)
let check_dependency_report declarations report =
  let open Sexp in
  let seen = ref 0 in
  let rec inspect ~test ~directory = function
    | Group [ Atom "tests"; body ] -> inspect ~test:true ~directory body
    | Group [ Atom "external_deps"; Group dependencies ] ->
        incr seen;
        List.iter
          (function
            | Group [ Atom name; Atom "required" ]
              when permitted declarations ~test directory name ->
                ()
            | Group (Atom name :: _) ->
                fail ("forbidden external OCaml dependency: " ^ name)
            | _ -> fail "invalid external dependency entry")
          dependencies
    | Group (Atom "external_deps" :: _) ->
        fail "invalid external dependency report"
    | Group [ Atom "internal_deps"; Group dependencies ] ->
        List.iter
          (function
            | Group [ Atom name; Atom "required" ]
              when owned_library declarations ~test directory name ->
                ()
            | Group (Atom name :: _) ->
                fail
                  (Printf.sprintf "forbidden internal OCaml dependency: %s (%s)"
                     name directory)
            | _ -> fail "invalid internal dependency entry")
          dependencies
    | Group (Atom "internal_deps" :: _) ->
        fail "invalid internal dependency report"
    | Group children ->
        let directory =
          Option.value (field "source_dir" children) ~default:directory
        in
        List.iter (inspect ~test ~directory) children
    | Atom _ -> ()
  in
  inspect ~test:false ~directory:"." report;
  !seen

let check_report declarations text =
  checked (fun () ->
      let report = parse_sexp ~what:"dependency report" Sexp.parse text in
      if check_dependency_report declarations report = 0 then
        fail "dependency report contained no dependency declarations")
