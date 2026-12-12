#include <caml/alloc.h>
#include <caml/custom.h>
#include <caml/memory.h>
#include <caml/mlvalues.h>
#include <stdint.h>
#include <string.h>
#if (defined(__unix__) || defined(__APPLE__)) && (defined(__aarch64__) || defined(__x86_64__))
#define AGX_EXECUTABLE_MAPPING
#include <sys/mman.h>
#include <unistd.h>
#endif

#ifdef AGX_EXECUTABLE_MAPPING
struct mapping { void *address; size_t length; };

static void release(value handle) {
  struct mapping *map = Data_custom_val(handle);
  if (map->address != NULL) munmap(map->address, map->length);
}

static const struct custom_operations operations = {
  .identifier = "agx.word_select.v1", .finalize = release
};
#endif

CAMLprim value agx_word_select_compile(value no, value yes) {
  CAMLparam2(no, yes);
  CAMLlocal2(handle, some);
#ifdef AGX_EXECUTABLE_MAPPING
  int64_t low = Long_val(no), high = Long_val(yes);
  /* The entry accepts an unboxed Boolean and returns an integer word. */
#if defined(__aarch64__)
  /* bti c; ldr x1, no; ldr x2, yes; cmp x0, #0; csel x0,x1,x2,eq; ret */
  uint32_t code[] = {0xd503245f, 0x580000a1, 0x580000c2, 0xf100001f,
                     0x9a820020, 0xd65f03c0, 0, 0, 0, 0};
  memcpy(code + 6, &low, 8);
  memcpy(code + 8, &high, 8);
#else
  /* endbr64; test edi,edi; movabs rax,no; movabs rcx,yes; cmovne rax,rcx; ret */
  unsigned char code[] = {0xf3,0x0f,0x1e,0xfa,0x85,0xff,0x48,0xb8,
    0,0,0,0,0,0,0,0,0x48,0xb9,0,0,0,0,0,0,0,0,0x48,0x0f,0x45,0xc1,0xc3};
  memcpy(code + 8, &low, 8);
  memcpy(code + 18, &high, 8);
#endif
  long page = sysconf(_SC_PAGESIZE);
  if (page <= 0 || (size_t)page < sizeof(code)) CAMLreturn(Val_none);
  handle = caml_alloc_custom_mem(&operations, sizeof(struct mapping), page);
  struct mapping *map = Data_custom_val(handle);
  map->address = NULL;
  map->length = page;
  void *address = mmap(NULL, page, PROT_READ | PROT_WRITE,
                       MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
  if (address == MAP_FAILED) CAMLreturn(Val_none);
  memcpy(address, code, sizeof(code));
  if (mprotect(address, page, PROT_READ | PROT_EXEC) != 0) {
    munmap(address, page);
    CAMLreturn(Val_none);
  }
  __builtin___clear_cache((char *)address, (char *)address + sizeof(code));
  map->address = address;
  some = caml_alloc_some(handle);
  CAMLreturn(some);
#else
  CAMLreturn(Val_none);
#endif
}

CAMLprim value agx_word_select_call(value handle, value input) {
#ifdef AGX_EXECUTABLE_MAPPING
  struct mapping *map = Data_custom_val(handle);
  return Val_long(((int64_t (*)(uint64_t))map->address)(Bool_val(input)));
#else
  /* No handles are published on this host. */
  return Val_long(0);
#endif
}
