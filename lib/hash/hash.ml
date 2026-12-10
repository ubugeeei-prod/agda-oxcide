(* An odd multiplier permutes a native int's bits. Rotate the previous state
   before mixing each word so the order of the words affects the result. *)
let[@inline always] int ~seed word =
  let rotated = (seed lsl 7) lor (seed lsr (Sys.int_size - 7)) in
  let mixed = rotated lxor word in
  mixed * 0x1e35_a7bd_6d91_4c37

external load64 : (string[@local_opt]) -> int -> (int64[@local_opt]) @@ portable
  = "%caml_string_get64u"

external load32 : (string[@local_opt]) -> int -> (int32[@local_opt]) @@ portable
  = "%caml_string_get32u"

let invalid_range = Invalid_argument "Hash.slice: invalid byte range"

let[@inline always] finish state =
  let folded = state lxor (state lsr 29) in
  let mixed = folded * 0x1e35_a7bd_6d91_4c37 in
  mixed lxor (mixed lsr 31)

let[@zero_alloc strict] slice ~seed (text @ local) ~start ~length =
  let size = String.length text in
  if start < 0 || length < 0 || start > size || length > size - start then
    raise_notrace invalid_range;
  let stop = start + length in
  let mutable state = int ~seed length in
  let mutable offset = start in
  while offset <= stop - 8 do
    let word = load64 text offset in
    (* All 56 consumed bits fit in a native int. The eighth byte remains for
       the next load or the tail. *)
    let word =
      if Sys.big_endian then Int64.shift_right_logical word 8 else word
    in
    state <- int ~seed:state (Int64.to_int word land 0xff_ffff_ffff_ffff);
    offset <- offset + 7
  done;
  if offset = stop then finish state
  else
    let mutable tail = 0 in
    let first_scalar =
      if (not Sys.big_endian) && stop - offset >= 4 then (
        tail <- Int32.to_int (load32 text offset) land 0xffff_ffff;
        offset + 4)
      else offset
    in
    for index = first_scalar to stop - 1 do
      let byte = Char.code (String.unsafe_get text index) in
      tail <- tail lor (byte lsl ((index - offset) * 8))
    done;
    finish (int ~seed:state tail)
