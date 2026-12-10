/* Copy once per module before releasing the OCaml domain lock. Rust never
   observes GC-managed pointers and never calls back into OCaml. */
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <caml/alloc.h>
#include <caml/fail.h>
#include <caml/memory.h>
#include <caml/mlvalues.h>
#include <caml/threads.h>
#include <caml/custom.h>

struct agx_cranelift_output {
  int32_t status;
  int64_t value;
  uint8_t *data;
  size_t length;
  size_t capacity;
};

extern struct agx_cranelift_output agx_cranelift_build(const int64_t *, size_t, int32_t);
extern void agx_cranelift_free(struct agx_cranelift_output);

static void release_output(value owner) {
  struct agx_cranelift_output *output =
      *(struct agx_cranelift_output **)Data_custom_val(owner);
  if (output) {
    if (output->data) agx_cranelift_free(*output);
    free(output);
  }
}

static struct custom_operations output_operations = {
  .identifier = "agx.cranelift.output.v1",
  .finalize = release_output,
  .compare = custom_compare_default,
  .hash = custom_hash_default,
  .serialize = custom_serialize_default,
  .deserialize = custom_deserialize_default,
  .compare_ext = custom_compare_ext_default,
  .fixed_length = custom_fixed_length_default
};

CAMLprim value agx_cranelift_compile(value mode, value commands) {
  CAMLparam2(mode, commands);
  CAMLlocal4(result, number, bytes, owner);
  size_t length = Wosize_val(commands);
  if (length > 1000000) caml_invalid_argument("Cranelift command buffer limit");
  owner = caml_alloc_custom(&output_operations, sizeof(void *), 0, 1);
  *(struct agx_cranelift_output **)Data_custom_val(owner) = NULL;
  struct agx_cranelift_output *output = calloc(1, sizeof(*output));
  if (!output) caml_raise_out_of_memory();
  *(struct agx_cranelift_output **)Data_custom_val(owner) = output;
  int64_t *copy = malloc((length ? length : 1) * sizeof(int64_t));
  if (!copy) caml_raise_out_of_memory();
  for (size_t i = 0; i < length; ++i) copy[i] = Long_val(Field(commands, i));
  int32_t action = (int32_t)Long_val(mode);
  caml_enter_blocking_section();
  *output = agx_cranelift_build(copy, length, action);
  free(copy);
  caml_leave_blocking_section();
  /* Native output stays owned until all OCaml allocations succeed. An OCaml
     custom block gives it a finalizer even when allocation raises. */
  number = caml_copy_int64(output->value);
  bytes = caml_alloc_initialized_string(output->length, (const char *)output->data);
  int status = output->status;
  agx_cranelift_free(*output);
  output->data = NULL;
  result = caml_alloc_tuple(3);
  Store_field(result, 0, Val_int(status));
  Store_field(result, 1, number);
  Store_field(result, 2, bytes);
  CAMLreturn(result);
}
