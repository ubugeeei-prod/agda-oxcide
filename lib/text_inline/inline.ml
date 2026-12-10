type t = #{ packed : int; spill : string or_null }

let max_inline_bytes = (Sys.int_size - 3) / 8
let invalid_range = Invalid_argument "Inline: invalid byte range"

let too_long =
  Invalid_argument "Inline.of_short_slice: range exceeds inline capacity"

let invalid_index = Invalid_argument "Inline.get: invalid byte index"

external load32 : (string[@local_opt]) -> int -> (int32[@local_opt]) @@ portable
  = "%caml_string_get32u"

let[@inline always] check_range size ~start ~length =
  if start < 0 || length < 0 || start > size - length then
    raise_notrace invalid_range

let[@zero_alloc strict] pack (source @ local) start length =
  let mutable payload = 0 in
  let first_scalar =
    if (not Sys.big_endian) && length >= 4 then (
      payload <- Int32.to_int (load32 source start) land ((1 lsl 32) - 1);
      4)
    else 0
  in
  for offset = first_scalar to length - 1 do
    let byte = Char.code (String.unsafe_get source (start + offset)) in
    payload <- payload lor (byte lsl (8 * offset))
  done;
  #{ packed = (payload lsl 3) lor length; spill = Null }

let[@zero_alloc strict] of_string source =
  let length = String.length source in
  if length <= max_inline_bytes then pack source 0 length
  else #{ packed = 0; spill = This source }

let[@zero_alloc strict] of_short_slice (source @ local) ~start ~length =
  check_range (String.length source) ~start ~length;
  if length > max_inline_bytes then raise_notrace too_long;
  pack source start length

let copy_slice (source @ local) ~start ~length =
  check_range (String.length source) ~start ~length;
  if length <= max_inline_bytes then pack source start length
  else
    let bytes = Bytes.create length in
    Bytes.unsafe_blit_string source start bytes 0 length;
    #{ packed = 0; spill = This (Bytes.unsafe_to_string bytes) }

let[@inline always] inline_length packed = packed land 7

let[@inline always] inline_byte packed index =
  Char.unsafe_chr ((packed lsr (3 + (8 * index))) land 255)

let[@zero_alloc strict] length value =
  match value.#spill with
  | Null -> inline_length value.#packed
  | This source -> String.length source

let[@zero_alloc strict] get value index =
  if index < 0 || index >= length value then raise_notrace invalid_index;
  match value.#spill with
  | Null -> inline_byte value.#packed index
  | This source -> String.unsafe_get source index

let[@zero_alloc strict] equal left right =
  match left.#spill with
  | Null -> (
      match right.#spill with
      | Null -> left.#packed = right.#packed
      | This _ -> false)
  | This left -> (
      match right.#spill with
      | Null -> false
      | This right -> String.equal left right)

let[@zero_alloc strict] write_inline packed (into @ local) at length =
  for index = 0 to length - 1 do
    Bytes.unsafe_set into (at + index) (inline_byte packed index)
  done

let[@zero_alloc strict] blit value ~(into @ local) ~at =
  let length = length value in
  check_range (Bytes.length into) ~start:at ~length;
  match value.#spill with
  | Null -> write_inline value.#packed into at length
  | This source -> Bytes.unsafe_blit_string source 0 into at length

let to_string value =
  match value.#spill with
  | This source -> source
  | Null ->
      let length = inline_length value.#packed in
      if length = 0 then ""
      else
        let bytes = Bytes.create length in
        write_inline value.#packed bytes 0 length;
        Bytes.unsafe_to_string bytes
