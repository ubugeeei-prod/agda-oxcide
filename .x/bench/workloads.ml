(* Deterministic workloads over text primitives and small checked sources.
   Each returns a checksum that its expected results determine. *)

type document_work = {
  statistics : unit -> Workspace.statistics;
  expect_reuse : bool;
}

type workload = {
  name : string;
  run : int -> int;
  results : int array;
  document_work : document_work option;
}

let variants = 4
let workload name run results = { name; run; results; document_work = None }

let[@inline always] repeat operation inputs iterations =
  let checksum = ref 0 in
  for index = 0 to iterations - 1 do
    checksum := !checksum + operation inputs.(index mod variants)
  done;
  !checksum

let scan_size = 1024
let needle = '\n'

let[@zero_alloc] scan_scalar inputs iterations =
  repeat
    (fun text -> Scan.scalar text needle ~start:0 ~length:scan_size)
    inputs iterations

let[@zero_alloc] scan_swar inputs iterations =
  repeat
    (fun text -> Scan.swar text needle ~start:0 ~length:scan_size)
    inputs iterations

let scans (scenario, position) =
  let results = Array.init variants position in
  let inputs =
    Array.mapi
      (fun variant offset ->
        String.init scan_size (fun index ->
            if index = offset then needle
            else Char.chr (32 + (((index * 17) + variant) mod 95))))
      results
  in
  [
    workload ("scan_scalar_" ^ scenario) (scan_scalar inputs) results;
    workload ("scan_swar_" ^ scenario) (scan_swar inputs) results;
  ]

type source_input = { source : Source.t; start : int; expected : string }

let source_length = 32

let[@zero_alloc] source_equal inputs iterations =
  repeat
    (fun input ->
      Bool.to_int
        (Source.equal_slice input.source ~start:input.start
           (Source.of_string input.expected)
           ~other_start:0 ~length:source_length))
    inputs iterations

(* Keep the allocation in this control even if the comparison is specialized. *)
let[@inline never] copy_slice source start =
  Source.slice source ~start ~length:source_length

let source_copy inputs iterations =
  repeat
    (fun input ->
      match copy_slice input.source input.start with
      | Some text -> Bool.to_int (String.equal text input.expected)
      | None -> failwith "invalid benchmark slice")
    inputs iterations

let sources () =
  let results = Array.init variants (fun index -> 1 - (index land 1)) in
  let inputs =
    Array.mapi
      (fun variant matches ->
        let expected = String.make source_length (Char.chr (97 + variant)) in
        let start = variant + 1 in
        let text = Bytes.of_string (String.make start '#' ^ expected ^ "!") in
        if matches = 0 then Bytes.set text (start + source_length - 1) '!';
        { source = Source.of_string (Bytes.to_string text); start; expected })
      results
  in
  [
    workload "source_equal" (source_equal inputs) results;
    workload "source_copy" (source_copy inputs) results;
  ]

let checked = function
  | Ok result -> result
  | Error (diagnostic : Check.diagnostic) ->
      failwith
        (Printf.sprintf "fixture at %d:%d: %s" diagnostic.line diagnostic.column
           diagnostic.message)

let checked_declarations result = Check.declarations (checked result)

let checking_sources level =
  Array.init variants (fun variant ->
      Source.of_string
        (List.init (variant + 1) (fun index ->
             Printf.sprintf "U%d : Set%s\nU%d = Set%s\n" index
               (if level = 0 then "₁" else "₂")
               index
               (if level = 0 then "" else "₁"))
        |> String.concat ""))

type document_input = {
  workspace : Workspace.t;
  document : Workspace.document;
  original : Source.t;
  identical : Source.t;
  alternative : Source.t;
}

let checking_documents originals alternatives =
  let workspace = Workspace.create () in
  Array.mapi
    (fun variant original ->
      let document =
        Workspace.open_document workspace
          ~uri:("agx-bench:///" ^ string_of_int variant)
          ~version:1 original
      in
      ignore (checked (Workspace.check document));
      let identical =
        Source.of_string
          (String.init (Source.length original) (Source.byte original))
      in
      {
        workspace;
        document;
        original;
        identical;
        alternative = alternatives.(variant);
      })
    originals

let checking () =
  let originals = checking_sources 0 in
  let alternatives = checking_sources 1 in
  let results = Array.init variants (fun variant -> variant + 1) in
  let cached = checking_documents originals alternatives in
  let noop = checking_documents originals alternatives in
  let changed = checking_documents originals alternatives in
  let update input source =
    Workspace.change input.workspace input.document
      ~version:(Workspace.version input.document + 1)
      source;
    checked_declarations (Workspace.check input.document)
  in
  [
    workload "check_fresh"
      (repeat (fun source -> checked_declarations (Check.run source)) originals)
      results;
    workload "check_cached"
      (repeat
         (fun input -> checked_declarations (Workspace.check input.document))
         cached)
      results;
    workload "check_noop_update"
      (repeat (fun input -> update input input.identical) noop)
      results;
    workload "check_changed"
      (repeat
         (fun input ->
           let source =
             if Workspace.version input.document land 1 = 1 then
               input.alternative
             else input.original
           in
           update input source)
         changed)
      results;
  ]

let workloads () =
  List.concat_map scans
    [
      ("early", fun index -> index + 1);
      ("late", fun index -> scan_size - index - 1);
      ("miss", fun _ -> scan_size);
    ]
  @ sources () @ checking ()
