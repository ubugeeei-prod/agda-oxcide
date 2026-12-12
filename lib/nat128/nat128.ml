(* Big-endian bytes give numeric ordering and a portable snapshot layout.
   Arithmetic uses base 256 so a product, carry and digit fit in 16 bits. *)
type t = string

let width = 16
let zero = String.make width '\000'
let scratch () = Bytes.make width '\000'
let digit x i = Char.code x.[i]
let get b i = Char.code (Bytes.get b i)
let put b i n = Bytes.set b i (Char.chr (n land 255))
let[@zero_alloc strict] (compare @ portable) a b = String.compare a b

let of_int n =
  if n < 0 then invalid_arg "Nat128.of_int";
  let out = scratch () in
  let mutable rest = n in
  for i = width - 1 downto 0 do
    put out i rest;
    rest <- rest lsr 8
  done;
  Bytes.unsafe_to_string out

let limit = of_int max_int

let to_int x =
  if compare x limit > 0 then None
  else
    let mutable n = 0 in
    for i = 0 to width - 1 do
      n <- (n lsl 8) lor digit x i
    done;
    Some n

let of_word ~high ~low =
  if high < 0 || low < 0 || high > 0xffff_ffff || low > 0xffff_ffff then
    invalid_arg "Nat128.of_word";
  let out = scratch () in
  Bytes.set_int32_be out 8 (Int32.of_int high);
  Bytes.set_int32_be out 12 (Int32.of_int low);
  Bytes.unsafe_to_string out

let low_word x =
  let half i = Int32.to_int (String.get_int32_be x i) land 0xffff_ffff in
  (half 8, half 12)

let multiply_add out radix n =
  let mutable carry = n in
  for i = width - 1 downto 0 do
    let v = (get out i * radix) + carry in
    put out i v;
    carry <- v lsr 8
  done;
  carry = 0

let of_digits ~radix digits =
  let out = scratch () in
  let rec loop i after_digit =
    if i = String.length digits then
      if after_digit then Some (Bytes.unsafe_to_string out) else None
    else
      match digits.[i] with
      | '_' when after_digit -> loop (i + 1) false
      | c ->
          let n =
            match c with
            | '0' .. '9' -> Char.code c - 48
            | 'A' .. 'F' -> Char.code c - 55
            | 'a' .. 'f' -> Char.code c - 87
            | _ -> 16
          in
          if n < radix && multiply_add out radix n then loop (i + 1) true
          else None
  in
  if radix < 2 || radix > 16 then None else loop 0 false

let to_string x =
  let remaining = Bytes.of_string x in
  let out = Bytes.create 39 in
  let rec write pos =
    let mutable carry = 0 in
    let mutable more = false in
    for i = 0 to width - 1 do
      let n = (carry lsl 8) lor get remaining i in
      put remaining i (n / 10);
      if n >= 10 then more <- true;
      carry <- n mod 10
    done;
    put out pos (48 + carry);
    if more then write (pos - 1) else Bytes.sub_string out pos (39 - pos)
  in
  write 38

let add x y =
  let out = scratch () in
  let mutable carry = 0 in
  for i = width - 1 downto 0 do
    let v = digit x i + digit y i + carry in
    put out i v;
    carry <- v lsr 8
  done;
  if carry = 0 then Some (Bytes.unsafe_to_string out) else None

let mul x y =
  let out = scratch () in
  let mutable overflow = false in
  for i = 0 to width - 1 do
    let factor = digit x (width - 1 - i) in
    if factor <> 0 then (
      let mutable carry = 0 in
      for j = width - 1 downto i do
        let v = get out (j - i) + (factor * digit y j) + carry in
        put out (j - i) v;
        carry <- v lsr 8
      done;
      if carry <> 0 then overflow <- true;
      for j = 0 to i - 1 do
        if digit y j <> 0 then overflow <- true
      done)
  done;
  if overflow then None else Some (Bytes.unsafe_to_string out)

let subtract out y =
  let mutable borrow = 0 in
  for i = width - 1 downto 0 do
    let v = get out i - digit y i - borrow in
    put out i v;
    borrow <- Bool.to_int (v < 0)
  done

let sub x y =
  if compare x y <= 0 then zero
  else
    let out = Bytes.of_string x in
    subtract out y;
    Bytes.unsafe_to_string out

let div_mod x y =
  if compare y zero = 0 then None
  else
    let quotient = scratch () and remainder = scratch () in
    for i = 0 to width - 1 do
      let mutable q = 0 in
      for bit = 7 downto 0 do
        (* The partial remainder never exceeds the consumed prefix of x. *)
        ignore (multiply_add remainder 2 ((digit x i lsr bit) land 1));
        if compare (Bytes.unsafe_to_string remainder) y >= 0 then (
          subtract remainder y;
          q <- q lor (1 lsl bit))
      done;
      put quotient i q
    done;
    Some (Bytes.unsafe_to_string quotient, Bytes.unsafe_to_string remainder)
