let[@zero_alloc] check source start length =
  if
    start < 0 || length < 0
    || start > String.length source
    || length > String.length source - start
  then invalid_arg "Scan: invalid byte range"

let[@zero_alloc] scalar source needle ~start ~length =
  check source start length;
  let position = ref start in
  let limit = start + length in
  while !position < limit && source.[!position] <> needle do
    incr position
  done;
  !position

(* Seven lanes fit below the sign bit of a native OCaml integer on the supported
   64-bit targets. Constructing the word explicitly is endian-independent and
   never reads past the validated range. No boxed int64 is needed. *)
let[@zero_alloc] word source position =
  Char.code source.[position]
  lor (Char.code source.[position + 1] lsl 8)
  lor (Char.code source.[position + 2] lsl 16)
  lor (Char.code source.[position + 3] lsl 24)
  lor (Char.code source.[position + 4] lsl 32)
  lor (Char.code source.[position + 5] lsl 40)
  lor (Char.code source.[position + 6] lsl 48)

let[@zero_alloc] swar source needle ~start ~length =
  check source start length;
  let low_bits = 0x01010101010101 in
  let high_bits = 0x80808080808080 in
  let repeated = Char.code needle * low_bits in
  let limit = start + length in
  let position = ref start in
  let candidate = ref false in
  while (not !candidate) && limit - !position >= 7 do
    let difference = word source !position lxor repeated in
    candidate :=
      (difference - low_bits) land lnot difference land high_bits <> 0;
    if not !candidate then position := !position + 7
  done;
  (* The mask can contain borrow-induced extra lane bits. Scalar refinement
     finds the first exact match rather than treating those bits as lane indices. *)
  while !position < limit && source.[!position] <> needle do
    incr position
  done;
  !position

external load64 : (string[@local_opt]) -> int -> (int64[@local_opt]) @@ portable
  = "%caml_string_get64u"

let[@inline always] contains_byte (word @ local) (repeated @ local) =
  let open Int64 in
  let difference = logxor word repeated in
  let low = sub difference 0x0101_0101_0101_0101L in
  logand (logand low (logxor difference (-1L))) 0x8080_8080_8080_8080L <> 0L

let[@zero_alloc] printable_ascii (source @ local) ~start ~stop ~first ~second =
  if start < 0 || stop < start || stop > String.length source then
    invalid_arg "Scan: invalid byte range";
  let mutable position = start in
  let last_word = stop - 8 in
  (if position <= last_word then
     let open Int64 in
     let repeated character =
       mul (of_int (Char.code character)) 0x0101_0101_0101_0101L
     in
     let first_word = repeated first in
     let second_word = repeated second in
     while
       position <= last_word
       &&
       let word = load64 source position in
       logand word 0x8080_8080_8080_8080L = 0L
       && logand (logor word (shift_left word 1)) 0x4040_4040_4040_4040L
          = 0x4040_4040_4040_4040L
       && (not (contains_byte word 0x7f7f_7f7f_7f7f_7f7fL))
       && (not (contains_byte word first_word))
       && not (contains_byte word second_word)
     do
       position <- position + 8
     done);
  while
    position < stop
    &&
    let byte = String.unsafe_get source position in
    byte >= ' ' && byte < '\x7f' && byte <> first && byte <> second
  do
    position <- position + 1
  done;
  position
