type symbol = { owner : unit ref; spelling : string; hash : int; index : int }

type t = {
  owner : unit ref;
  capacity : int;
  max_bytes : int;
  max_length : int;
  max_bucket_length : int;
  mutable count : int;
  mutable bytes : int;
  seed : int;
  mutable buckets : symbol list array;
}

type resource = Spelling_bytes | Retained_bytes | Collision_chain

exception Capacity_exhausted
exception Resource_exhausted of resource

let create_with_limits ~capacity ~max_bytes ~max_length ~max_bucket_length =
  if capacity < 0 || max_bytes < 0 || max_length < 0 || max_bucket_length < 0
  then invalid_arg "Intern.create_with_limits: negative limit";
  {
    owner = ref ();
    capacity;
    max_bytes;
    max_length;
    max_bucket_length;
    count = 0;
    bytes = 0;
    seed = Random.bits ();
    buckets = Array.make 1 [];
  }

let create ~capacity =
  create_with_limits ~capacity
    ~max_bytes:(64 * 1024 * 1024)
    ~max_length:(1024 * 1024) ~max_bucket_length:64

let length store = store.count
let retained_bytes store = store.bytes
let bucket_index hash buckets = hash land (Array.length buckets - 1)

let[@zero_alloc] rec find hash source start length = function
  | [] -> raise Not_found
  | symbol :: rest ->
      if
        symbol.hash = hash
        && String.length symbol.spelling = length
        && Source.equal_slice source ~start
             (Source.of_string symbol.spelling)
             ~other_start:0 ~length
      then symbol
      else find hash source start length rest

(* Doubling splits each chain; it never lengthens one. Build the replacement
   before publishing it so an allocation failure cannot discard old entries. *)
let grow store =
  let size = Array.length store.buckets in
  if
    store.count >= size && size < store.capacity
    && size <= Sys.max_array_length / 2
  then (
    let buckets = Array.make (size * 2) [] in
    Array.iter
      (List.iter (fun symbol ->
           let index = bucket_index symbol.hash buckets in
           buckets.(index) <- symbol :: buckets.(index)))
      store.buckets;
    store.buckets <- buckets)

let[@zero_alloc] hash_slice store source ~start ~length =
  if
    start < 0 || length < 0
    || start > Source.length source
    || length > Source.length source - start
  then invalid_arg "Intern: invalid byte range";
  if length > store.max_length then raise (Resource_exhausted Spelling_bytes);
  let hash = ref store.seed in
  for index = start to start + length - 1 do
    hash := !hash lxor Char.code (Source.byte source index) * 65599 land max_int
  done;
  !hash

let lookup store source ~start ~length =
  let hash = hash_slice store source ~start ~length in
  let bucket = store.buckets.(bucket_index hash store.buckets) in
  match find hash source start length bucket with
  | symbol -> Some symbol
  | exception Not_found -> None

let intern store source ~start ~length =
  let hash = hash_slice store source ~start ~length in
  let bucket = store.buckets.(bucket_index hash store.buckets) in
  match find hash source start length bucket with
  | symbol -> symbol
  | exception Not_found ->
      if store.count = store.capacity then raise Capacity_exhausted;
      if length > store.max_bytes - store.bytes then
        raise (Resource_exhausted Retained_bytes);
      grow store;
      let index = bucket_index hash store.buckets in
      let bucket = store.buckets.(index) in
      if List.length bucket >= store.max_bucket_length then
        raise (Resource_exhausted Collision_chain);
      let spelling =
        match Source.slice source ~start ~length with
        | Some spelling -> spelling
        | None -> assert false
      in
      let symbol =
        { owner = store.owner; spelling; hash; index = store.count }
      in
      store.buckets.(index) <- symbol :: bucket;
      store.count <- store.count + 1;
      store.bytes <- store.bytes + length;
      symbol

let spelling store (symbol : symbol) =
  if symbol.owner != store.owner then
    invalid_arg "Intern.spelling: foreign owner";
  symbol.spelling

let same left right = left == right

let[@zero_alloc] index store (symbol : symbol) =
  if symbol.owner != store.owner then invalid_arg "Intern.index: foreign owner";
  symbol.index

let intern_text store (view : Text.slice) =
  intern store
    (Source.of_string (Text.to_string view.#text))
    ~start:view.#byte_start ~length:view.#byte_length
