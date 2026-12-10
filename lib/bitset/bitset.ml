type t =
  | Word of { capacity : int; mutable bits : int64_u }
  | Words of { capacity : int; bits : bytes }

let create ~capacity =
  if capacity < 0 then invalid_arg "Bitset.create: negative capacity";
  if capacity <= 64 then Word { capacity; bits = #0L }
  else
    let words = ((capacity - 1) lsr 6) + 1 in
    if words > Sys.max_string_length / 8 then
      invalid_arg "Bitset.create: capacity exceeds storage limit";
    Words { capacity; bits = Bytes.make (words * 8) '\000' }

let[@inline always] [@zero_alloc strict] capacity (set @ local) =
  match set with Word { capacity; _ } | Words { capacity; _ } -> capacity

(* A small set holds one unboxed word. Larger sets store whole native-endian
   words in a single unscanned block. *)
external box_word : int64_u -> (int64[@local_opt]) @@ portable = "%box_int64"

external unbox_word : (int64[@local_opt]) -> int64_u @@ portable
  = "%unbox_int64"

external load : (bytes[@local_opt]) -> int -> (int64[@local_opt]) @@ portable
  = "%caml_bytes_get64u"

external store : (bytes[@local_opt]) -> int -> (int64[@local_opt]) -> unit
  @@ portable = "%caml_bytes_set64u"

let[@inline always] offset index = (index lsr 6) lsl 3
let[@inline always] mask index = Int64.shift_left 1L (index land 63)

let[@inline always] load_word (set @ local) index =
  match set with
  | Word { bits; _ } -> bits
  | Words { bits; _ } -> unbox_word (load bits (offset index))

let[@inline always] store_word (set @ local) index (word @ local) =
  match set with
  | Word slot -> slot.bits <- unbox_word word
  | Words { bits; _ } -> store bits (offset index) word

let[@inline always] in_range (set @ local) index =
  index >= 0 && index < capacity set

let[@zero_alloc strict] contains (set @ local) index =
  in_range set index
  && Int64.logand (box_word (load_word set index)) (mask index) <> 0L

let[@zero_alloc] insert (set @ local) index =
  if not (in_range set index) then invalid_arg "Bitset.insert: index";
  store_word set index
    (Int64.logor (box_word (load_word set index)) (mask index))

let[@zero_alloc] remove (set @ local) index =
  if not (in_range set index) then invalid_arg "Bitset.remove: index";
  let word = box_word (load_word set index) in
  let mask = mask index in
  let present = Int64.logand word mask <> 0L in
  if present then store_word set index (Int64.logand word (Int64.lognot mask));
  present

let[@zero_alloc strict] clear (set @ local) =
  match set with
  | Word slot -> slot.bits <- #0L
  | Words { bits; _ } -> Bytes.unsafe_fill bits 0 (Bytes.length bits) '\000'

let[@zero_alloc strict] is_empty (set @ local) =
  match set with
  | Word { bits; _ } -> box_word bits = 0L
  | Words { bits; _ } ->
      let length = Bytes.length bits in
      let mutable offset = 0 in
      while offset < length && load bits offset = 0L do
        offset <- offset + 8
      done;
      offset = length
