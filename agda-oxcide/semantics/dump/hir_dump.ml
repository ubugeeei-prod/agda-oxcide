type error = Output_limit | Node_limit | Depth_limit

let error_message = function
  | Output_limit -> "HIR dump exceeded its byte limit"
  | Node_limit -> "HIR dump exceeded its node limit"
  | Depth_limit -> "HIR dump exceeded its depth limit"

exception Limit of error

type output = {
  checked : Check.t;
  text : Build.t;
  max_bytes : int;
  max_depth : int;
  mutable nodes : int;
  occurrences : int array;
  meta_ordinals : (int, int) Hashtbl.t;
  pending_metas : int Queue.t;
}

let visit out depth =
  if depth > out.max_depth then raise_notrace (Limit Depth_limit);
  if out.nodes = 0 then raise_notrace (Limit Node_limit);
  out.nodes <- out.nodes - 1

let reserve out length =
  if length > out.max_bytes - Build.length out.text then
    raise_notrace (Limit Output_limit)

let add out text =
  reserve out (String.length text);
  Build.append out.text text

let int out value = add out (string_of_int value)
let bool out value = add out (if value then "true" else "false")
let space out = add out " "
let close out = add out ")"

let field out name =
  space out;
  add out name;
  add out "="

let form out name =
  add out "(";
  add out name

let formatting_control scalar =
  (scalar >= 0x80 && scalar <= 0x9f)
  || scalar = 0x061c
  || (scalar >= 0x200b && scalar <= 0x200f)
  || (scalar >= 0x2028 && scalar <= 0x202e)
  || (scalar >= 0x2060 && scalar <= 0x206f)
  || scalar = 0xfeff

let quote_slice out text ~start ~length =
  let stop = start + length in
  reserve out length;
  add out "\"";
  let flush first last =
    if last > first then (
      reserve out (last - first);
      Build.append_slice out.text text ~start:first ~length:(last - first))
  in
  let rec scan first offset =
    if offset = stop then flush first offset
    else
      let byte = String.unsafe_get text offset in
      let escaped width escape =
        flush first offset;
        add out escape;
        let next = offset + width in
        scan next next
      in
      match byte with
      | '"' -> escaped 1 "\\\""
      | '\\' -> escaped 1 "\\\\"
      | '\n' -> escaped 1 "\\n"
      | '\r' -> escaped 1 "\\r"
      | '\t' -> escaped 1 "\\t"
      | _ ->
          let code = Char.code byte in
          if code < 0x20 || code = 0x7f then
            escaped 1 (Printf.sprintf "\\x%02x" code)
          else if code < 0x80 then scan first (offset + 1)
          else
            let scalar = Utf8.decode text ~offset in
            if scalar.#scalar < 0 || scalar.#width > stop - offset then
              escaped 1 (Printf.sprintf "\\x%02x" code)
            else if formatting_control scalar.#scalar then
              escaped scalar.#width (Printf.sprintf "\\u{%x}" scalar.#scalar)
            else scan first (offset + scalar.#width)
  in
  scan start start;
  add out "\""

let quote out text = quote_slice out text ~start:0 ~length:(String.length text)

let global out id =
  quote out (Check.Hir.global_name out.checked id);
  let occurrence = out.occurrences.(id) in
  if occurrence > 1 then (
    add out "#";
    int out occurrence)

let meta out id =
  let ordinal =
    match Hashtbl.find_opt out.meta_ordinals id with
    | Some ordinal -> ordinal
    | None ->
        let ordinal = Hashtbl.length out.meta_ordinals in
        Hashtbl.add out.meta_ordinals id ordinal;
        Queue.add id out.pending_metas;
        ordinal
  in
  add out "?";
  int out ordinal

let binder out (binding : Core.binder) =
  add out
    (match binding.visibility with
    | Explicit -> "explicit"
    | Implicit -> "implicit"
    | Instance -> "instance");
  if binding.irrelevant then add out " irrelevant";
  space out;
  quote out binding.name

let literal out (node : Core.literal) =
  match node with
  | Nat value ->
      add out "(nat ";
      int out value;
      close out
  | Text value ->
      add out "(text ";
      quote out value;
      close out
  | Character value ->
      add out "(char ";
      int out value;
      close out

let rec term out depth (node : Core.term) =
  visit out depth;
  let child = depth + 1 in
  match node with
  | Var index ->
      add out "(var ";
      int out index;
      close out
  | Def id ->
      add out "(def ";
      global out id;
      close out
  | Con id ->
      add out "(con ";
      global out id;
      close out
  | Meta id -> meta out id
  | Lam (binding, body) ->
      add out "(lam ";
      binder out binding;
      space out;
      term out child body;
      close out
  | Pi (binding, domain, codomain) ->
      add out "(pi ";
      binder out binding;
      space out;
      term out child domain;
      space out;
      term out child codomain;
      close out
  | App (fn, argument) ->
      add out "(app ";
      term out child fn;
      space out;
      term out child argument;
      close out
  | Proj (record, index, id) ->
      add out "(proj ";
      global out id;
      field out "field";
      int out index;
      space out;
      term out child record;
      close out
  | Sort (Universe level) ->
      add out "(set ";
      term out child level;
      close out
  | Sort (Proposition level) ->
      add out "(prop ";
      term out child level;
      close out
  | Sort (Omega level) ->
      add out "(omega ";
      int out level;
      close out
  | Lit atom -> literal out atom

let rec value out depth (node : Core.value) =
  visit out depth;
  let child = depth + 1 in
  match node with
  | VRigid (level, spine) ->
      add out "(rigid ";
      int out level;
      eliminations out child spine;
      close out
  | VFlex (id, spine) ->
      add out "(flex ";
      meta out id;
      eliminations out child spine;
      close out
  | VDef (id, spine) ->
      add out "(neutral ";
      global out id;
      eliminations out child spine;
      close out
  | VBlocked (id, spine, blocker) ->
      add out "(blocked ";
      global out id;
      field out "on";
      if blocker = Core.rigid then add out "rigid"
      else if Core.is_undefined blocker then
        global out (Core.undefined_function blocker)
      else meta out blocker;
      eliminations out child spine;
      close out
  | VCon (id, arguments) ->
      add out "(constructor ";
      global out id;
      List.iter
        (fun argument ->
          space out;
          value out child argument)
        arguments;
      close out
  | VLam (binding, body) ->
      add out "(lambda ";
      binder out binding;
      closure out child body;
      close out
  | VPi (binding, domain, codomain) ->
      add out "(function-type ";
      binder out binding;
      space out;
      value out child domain;
      closure out child codomain;
      close out
  | VSort (VUniverse level) ->
      add out "(set ";
      value out child level;
      close out
  | VSort (VProposition level) ->
      add out "(prop ";
      value out child level;
      close out
  | VSort (VOmega level) ->
      add out "(omega ";
      int out level;
      close out
  | VLit atom -> literal out atom
  | VLevel (literal, atoms) ->
      add out "(level ";
      int out literal;
      List.iter
        (fun (atom, offset) ->
          add out " (offset ";
          int out offset;
          space out;
          value out child atom;
          close out)
        atoms;
      close out

and closure out depth (body : Core.closure) =
  visit out depth;
  add out " (closure ";
  term out (depth + 1) body.body;
  add out " (environment";
  List.iter
    (fun item ->
      space out;
      value out (depth + 1) item)
    body.env;
  add out "))"

and eliminations out depth (spine : Core.spine) =
  List.iter
    (fun (elim : Core.elim) ->
      visit out depth;
      match elim with
      | EApp argument ->
          add out " (arg ";
          value out (depth + 1) argument;
          close out
      | EProj (field_index, id) ->
          add out " (projection ";
          global out id;
          field out "field";
          int out field_index;
          close out)
    spine

let line out depth =
  add out "\n";
  for _ = 1 to depth do
    add out "  "
  done

external shared_get : 'a array @ shared -> int -> 'a @ shared @@ portable
  = "%array_safe_get"

external shared_length : 'a array @ shared -> int @@ portable = "%array_length"

let rec tree out depth (node @ shared) =
  visit out depth;
  match (node : Core.tree) with
  | Body body ->
      add out "(body ";
      term out (depth + 1) body;
      close out
  | Bind rest ->
      form out "bind";
      line out depth;
      tree out (depth + 1) rest;
      close out
  | Bound (bound, rest) ->
      add out "(bound ";
      term out (depth + 1) bound;
      line out depth;
      tree out (depth + 1) rest;
      close out
  | Split { slot; data; branches } ->
      form out "split";
      field out "slot";
      int out slot;
      field out "data";
      global out data;
      for ordinal = 0 to shared_length branches - 1 do
        visit out (depth + 1);
        line out depth;
        match shared_get branches ordinal with
        | None ->
            add out "(missing ";
            int out ordinal;
            close out
        | Some (fields, body) ->
            add out "(branch ";
            int out ordinal;
            field out "fields";
            int out fields;
            line out (depth + 1);
            tree out (depth + 2) body;
            close out
      done;
      close out
  | Unreachable -> add out "(unreachable)"

let builtin (node : Core.builtin) =
  match node with
  | Nat_plus -> "nat-plus"
  | Nat_minus -> "nat-minus"
  | Nat_times -> "nat-times"
  | Nat_equal -> "nat-equal"
  | Nat_less -> "nat-less"
  | Nat_div_helper -> "nat-div-helper"
  | Nat_mod_helper -> "nat-mod-helper"

let primitive out (node : Core.primitive) =
  match node with
  | Level_type -> add out "level-type"
  | Level_zero -> add out "level-zero"
  | Level_suc -> add out "level-suc"
  | Level_max -> add out "level-max"
  | Strict Force -> add out "force"
  | Strict (Force_lemma id) ->
      add out "force-lemma";
      field out "refl";
      global out id

let array out label item (entries @ shared) =
  line out 1;
  form out label;
  for index = 0 to shared_length entries - 1 do
    visit out 1;
    space out;
    item out (shared_get entries index)
  done;
  close out

let definition out (node @ shared) =
  match (node : Core.definition) with
  | Axiom -> add out "axiom"
  | Function fn -> (
      add out "function";
      Option.iter
        (fun op ->
          field out "builtin";
          add out (builtin op))
        fn.builtin;
      Option.iter
        (fun constant ->
          line out 1;
          add out "constant ";
          value out 1 constant)
        fn.constant;
      match fn.tree with
      | None -> ()
      | Some body ->
          line out 1;
          add out "tree ";
          tree out 2 body)
  | Datatype data ->
      add out (if data.record then "record" else "datatype");
      field out "parameters";
      int out data.parameters;
      field out "indices";
      int out data.indices;
      field out "eta";
      bool out data.eta;
      field out "defined";
      bool out data.defined;
      array out "constructors" global data.constructors;
      array out "projections" global data.projections;
      array out "irrelevant-fields" bool data.irrelevant;
      array out "positive-parameters" bool data.positive
  | Constructor con ->
      add out "constructor";
      field out "data";
      global out con.datatype;
      field out "ordinal";
      int out con.ordinal;
      field out "parameters";
      int out con.parameters;
      field out "fields";
      int out con.fields
  | Primitive implementation ->
      add out "primitive ";
      primitive out implementation

let occurrences checked count max_bytes =
  let names = Hashtbl.create ~random:true (min count 128) in
  let remaining = ref max_bytes in
  Array.init count (fun id ->
      let name = Check.Hir.global_name checked id in
      if id >= Check.Hir.first_definition then (
        let bytes = String.length name in
        if bytes > !remaining then raise_notrace (Limit Output_limit);
        remaining := !remaining - bytes);
      let ordinal = 1 + Option.value (Hashtbl.find_opt names name) ~default:0 in
      Hashtbl.replace names name ordinal;
      ordinal)

let byte_limit = 1024 * 1024
let node_limit = 200_000
let depth_limit = 256

let render ?(max_bytes = byte_limit) ?(max_nodes = node_limit)
    ?(max_depth = depth_limit) checked =
  if
    max_bytes < 0 || max_bytes > byte_limit || max_nodes < 0
    || max_nodes > node_limit || max_depth < 0 || max_depth > depth_limit
  then invalid_arg "Hir_dump.render: invalid limits";
  try
    let count = Check.Hir.global_count checked in
    let definitions = count - Check.Hir.first_definition in
    if definitions > max_nodes then raise_notrace (Limit Node_limit);
    let out =
      {
        checked;
        text =
          Build.create ~initial_capacity:(min 4096 max_bytes) ~limit:max_bytes;
        max_bytes;
        max_depth;
        nodes = max_nodes;
        occurrences = occurrences checked count max_bytes;
        pending_metas = Queue.create ();
        meta_ordinals = Hashtbl.create 32;
      }
    in
    add out "agx-ir hir v1\nenvironment checked-definition-order\nsource";
    Option.iter
      (fun (bytes, start, length) ->
        field out "module";
        quote_slice out bytes ~start ~length)
      (Check.Hir.module_name checked);
    field out "bytes";
    int out (Check.Hir.source_bytes checked);
    field out "declarations";
    int out (Check.declarations checked);
    field out "environment-definitions";
    int out definitions;
    add out "\n";
    for id = Check.Hir.first_definition to count - 1 do
      visit out 0;
      let type_, entry = Check.Hir.definition checked id in
      add out "\ndefinition ";
      global out id;
      line out 1;
      add out "type ";
      term out 1 type_;
      line out 1;
      add out "kind ";
      definition out entry;
      add out "\n"
    done;
    while not (Queue.is_empty out.pending_metas) do
      visit out 0;
      let id = Queue.take out.pending_metas in
      let origin, frozen, kept, solution = Check.Hir.meta checked id in
      add out "\nmeta ";
      meta out id;
      field out "origin-token";
      int out origin;
      field out "frozen";
      bool out frozen;
      field out "kept";
      bool out kept;
      (match solution with
      | None -> add out " unsolved"
      | Some solution ->
          line out 1;
          add out "solution ";
          value out 1 solution);
      add out "\n"
    done;
    Ok (Build.contents out.text)
  with Limit error -> Error error
