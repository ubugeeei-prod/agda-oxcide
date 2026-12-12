/* Every closed scalar specializes to a literal. Only the fixed return
   template depends on the instruction set. The immediate is always data. */
#include <caml/mlvalues.h>
#include <stdint.h>
#include <string.h>
#include <sys/mman.h>

CAMLprim value agx_jit_execute_constant(value scalar) {
  uint64_t number = Long_val(scalar);
#if defined(__aarch64__)
  /* bti c; ldr x0, [pc, #12]; ret; nop; .quad number */
  uint32_t code[] = {0xd503245f, 0x58000060, 0xd65f03c0, 0xd503201f, 0, 0};
  memcpy(code + 4, &number, sizeof(number));
#elif defined(__x86_64__)
  /* endbr64; movabs rax, number; ret */
  unsigned char code[] = {0xf3, 0x0f, 0x1e, 0xfa, 0x48, 0xb8,
                          0, 0, 0, 0, 0, 0, 0, 0, 0xc3};
  memcpy(code + 6, &number, sizeof(number));
#else
  return Val_long(-1);
#endif
#if defined(__aarch64__) || defined(__x86_64__)
  void *memory = mmap(NULL, sizeof(code), PROT_READ | PROT_WRITE,
                      MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
  if (memory == MAP_FAILED) return Val_long(-1);
  memcpy(memory, code, sizeof(code));
  value result = Val_long(-1);
  if (mprotect(memory, sizeof(code), PROT_READ | PROT_EXEC) == 0) {
    __builtin___clear_cache((char *)memory, (char *)memory + sizeof(code));
    uint64_t returned = ((uint64_t (*)(void))memory)();
    result = returned <= (uint64_t)Max_long ? Val_long(returned) : Val_long(-2);
  }
  if (munmap(memory, sizeof(code)) != 0) return Val_long(-1);
  return result;
#endif
}
