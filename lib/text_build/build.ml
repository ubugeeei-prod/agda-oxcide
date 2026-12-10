type t = { mutable storage : bytes; mutable used : int; limit : int }

let create ~initial_capacity ~limit =
  if
    initial_capacity < 0 || limit < initial_capacity
    || limit > Sys.max_string_length
  then invalid_arg "Build.create: capacity or limit";
  { storage = Bytes.create initial_capacity; used = 0; limit }

let[@zero_alloc] length buffer = buffer.used
let[@zero_alloc] capacity buffer = Bytes.length buffer.storage
let[@zero_alloc] clear buffer = buffer.used <- 0

let reserve buffer added =
  if added > buffer.limit - buffer.used then
    invalid_arg "Build: size limit exceeded";
  let required = buffer.used + added in
  let capacity = Bytes.length buffer.storage in
  if required > capacity then (
    let doubled =
      if capacity > buffer.limit - capacity then buffer.limit else capacity * 2
    in
    let storage = Bytes.create (max required doubled) in
    Bytes.blit buffer.storage 0 storage 0 buffer.used;
    buffer.storage <- storage)

let append_slice buffer source ~start ~length =
  if
    start < 0 || length < 0
    || start > String.length source
    || length > String.length source - start
  then invalid_arg "Build.append_slice: invalid byte range";
  reserve buffer length;
  Bytes.blit_string source start buffer.storage buffer.used length;
  buffer.used <- buffer.used + length

let append buffer source =
  append_slice buffer source ~start:0 ~length:(String.length source)

let append_scalar buffer scalar =
  let width = Uchar.utf_8_byte_length scalar in
  reserve buffer width;
  ignore
    (Utf8.encode_into buffer.storage ~offset:buffer.used (Uchar.to_int scalar));
  buffer.used <- buffer.used + width

let contents buffer = Bytes.sub_string buffer.storage 0 buffer.used

let append_bytes_slice buffer source ~start ~length =
  if
    start < 0 || length < 0
    || start > Bytes.length source
    || length > Bytes.length source - start
  then invalid_arg "Build.append_bytes_slice: invalid byte range";
  reserve buffer length;
  Bytes.blit source start buffer.storage buffer.used length;
  buffer.used <- buffer.used + length
