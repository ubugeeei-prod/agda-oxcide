type order = Unknown | Le | Lt

(* Row-major cells, one byte each: 0 unknown, 1 not larger, 2 smaller. A
   string is immutable, compact, and a valid hash-table key. *)
type matrix = { rows : int; columns : int; cells : string }

exception Resource_exhausted

let[@zero_alloc] code = function Unknown -> 0 | Le -> 1 | Lt -> 2
let[@zero_alloc] decode = function 0 -> Unknown | 1 -> Le | _ -> Lt

let[@zero_alloc] compose_order left right =
  match (left, right) with
  | Unknown, _ | _, Unknown -> Unknown
  | Lt, _ | _, Lt -> Lt
  | Le, Le -> Le

let[@zero_alloc] best left right =
  match (left, right) with
  | Lt, _ | _, Lt -> Lt
  | Le, _ | _, Le -> Le
  | Unknown, Unknown -> Unknown

let matrix ~rows ~columns cell =
  if rows < 0 || columns < 0 then
    invalid_arg "Size_change.matrix: negative size";
  let cells = Bytes.create (rows * columns) in
  for row = 0 to rows - 1 do
    for column = 0 to columns - 1 do
      Bytes.unsafe_set cells
        ((row * columns) + column)
        (Char.unsafe_chr (code (cell row column)))
    done
  done;
  { rows; columns; cells = Bytes.unsafe_to_string cells }

let rows matrix = matrix.rows
let columns matrix = matrix.columns

let[@zero_alloc] get matrix row column =
  if row < 0 || row >= matrix.rows || column < 0 || column >= matrix.columns
  then Unknown
  else
    decode
      (Char.code
         (String.unsafe_get matrix.cells ((row * matrix.columns) + column)))

(* [first] relates the middle function's arguments to the caller's parameters;
   [second] relates the callee's arguments to the middle function's
   parameters. The result relates the callee's arguments to the caller's
   parameters through every middle parameter. *)
let compose ~first ~second =
  matrix ~rows:second.rows ~columns:first.columns (fun row column ->
      let result = ref Unknown in
      for middle = 0 to min second.columns first.rows - 1 do
        result :=
          best !result
            (compose_order (get second row middle) (get first middle column))
      done;
      !result)

let equal left right =
  left.rows = right.rows
  && left.columns = right.columns
  && String.equal left.cells right.cells

let idempotent matrix = equal (compose ~first:matrix ~second:matrix) matrix

let decreases matrix =
  let found = ref false in
  for index = 0 to min matrix.rows matrix.columns - 1 do
    if get matrix index index = Lt then found := true
  done;
  !found

type edge = { caller : int; callee : int; relation : matrix }

type t = {
  max_edges : int;
  known : (int * int * int * int * string, unit) Hashtbl.t;
  outgoing : (int, edge list) Hashtbl.t;
  incoming : (int, edge list) Hashtbl.t;
  pending : edge Queue.t;
  mutable count : int;
}

let create ?(max_edges = 20_000) () =
  if max_edges < 0 then invalid_arg "Size_change.create: negative limit";
  {
    max_edges;
    known = Hashtbl.create 64;
    outgoing = Hashtbl.create 16;
    incoming = Hashtbl.create 16;
    pending = Queue.create ();
    count = 0;
  }

let edges graph = graph.count

let add graph ~caller ~callee relation =
  let key = (caller, callee, relation.rows, relation.columns, relation.cells) in
  if not (Hashtbl.mem graph.known key) then (
    if graph.count = graph.max_edges then raise Resource_exhausted;
    graph.count <- graph.count + 1;
    Hashtbl.replace graph.known key ();
    let edge = { caller; callee; relation } in
    let push table key =
      Hashtbl.replace table key
        (edge :: Option.value (Hashtbl.find_opt table key) ~default:[])
    in
    push graph.outgoing caller;
    push graph.incoming callee;
    Queue.add edge graph.pending)

(* Close the graph under composition, then look for an idempotent loop without
   a strictly decreasing argument. Such a loop can repeat forever. *)
let check graph =
  while not (Queue.is_empty graph.pending) do
    let edge = Queue.pop graph.pending in
    List.iter
      (fun next ->
        add graph ~caller:edge.caller ~callee:next.callee
          (compose ~first:edge.relation ~second:next.relation))
      (Option.value (Hashtbl.find_opt graph.outgoing edge.callee) ~default:[]);
    List.iter
      (fun previous ->
        add graph ~caller:previous.caller ~callee:edge.callee
          (compose ~first:previous.relation ~second:edge.relation))
      (Option.value (Hashtbl.find_opt graph.incoming edge.caller) ~default:[])
  done;
  let failing = ref None in
  Hashtbl.iter
    (fun _ edges ->
      List.iter
        (fun edge ->
          if
            edge.caller = edge.callee && idempotent edge.relation
            && not (decreases edge.relation)
          then
            match !failing with
            | Some other when other <= edge.caller -> ()
            | _ -> failing := Some edge.caller)
        edges)
    graph.outgoing;
  !failing
