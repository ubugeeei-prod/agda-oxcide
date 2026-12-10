type value = int
type t = int

let none = max_int
let invalid = Invalid_argument "Int_option.get: absent integer"
let[@inline always] of_int value = value
let[@inline always] some value = value
let[@inline always] is_none value = Int.equal value none
let[@inline always] matches optional value = Int.equal optional value
let[@inline always] to_int value = value

let[@inline always] get value =
  if is_none value then raise_notrace invalid;
  value
