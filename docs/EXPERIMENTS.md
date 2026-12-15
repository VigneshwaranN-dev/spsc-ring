# Systems & C++20 Lab Experiments Log

This document records small, self-contained experiments that test assumptions about
how C and C++ code is compiled and linked. Each entry states the question being
asked, how to reproduce it, what actually happened, and why it matters.

The experiments are intentionally tiny: the goal is to isolate one compiler or
linker behaviour at a time, not to build a complete program.

**Prerequisites**

- Linux on x86-64 (the assembly shown is GCC's AT&T syntax).
- `gcc`, `g++`, `make`, and `nm` (part of binutils).
- Run the commands from inside each experiment's directory.

**Reading the `nm` output**

`nm` lists the symbols in an object file. Two letters appear in these experiments:

| Letter | Meaning |
| ------ | ------- |
| `T`    | The symbol is **defined** in this object file (in the text/code section). |
| `U`    | The symbol is **undefined** here and must be supplied by another object file at link time. |

---

## Experiment 01a: C++ Name Mangling & `extern "C"`

**Directory:** [`experiments/01a_c_vs_ccp_funname/`](../experiments/01a_c_vs_ccp_funname/)

**Files:** [`caller.c`](../experiments/01a_c_vs_ccp_funname/caller.c) ·
[`mangled.cpp`](../experiments/01a_c_vs_ccp_funname/mangled.cpp) ·
[`unmangled.cpp`](../experiments/01a_c_vs_ccp_funname/unmangled.cpp) ·
[`Makefile`](../experiments/01a_c_vs_ccp_funname/Makefile)

### The question

If a C program calls a function that is defined in C++, will the two object files
link together? The C++ side is compiled twice: once as a normal C++ function and
once wrapped in `extern "C"`.

### Background: why names get mangled

C++ allows function overloading, so `my_func(int)` and `my_func(double)` can both
exist. A traditional linker only knows plain names, so the compiler must encode
the parameter types into the symbol name. This is called **name mangling**.

For example, `void my_func(int)` becomes `_Z7my_funci`:

- `_Z` — marks the start of a mangled name,
- `7my_func` — the function name, prefixed by its length (`7`),
- `i` — the parameter type (`int`).

C has no overloading, so a C compiler emits the plain name `my_func`. The linker
matches symbols by exact name, which is why a mismatch produces an
`undefined reference` error.

`extern "C"` tells the C++ compiler to skip mangling and emit the plain C name,
making the function callable from C.

### What the code does

- `caller.c` declares `void my_func(int);` and calls it with `42`.
- `mangled.cpp` defines `my_func` as ordinary C++ (mangled name).
- `unmangled.cpp` defines the same function with `extern "C"` (plain name).

### Reproduce it

```sh
make symbols     # build the .o files and inspect their symbols with nm
make test_fail   # link the C caller against the mangled C++ object (expected to fail)
make test_ok     # link the C caller against the extern "C" object (expected to succeed)
```

### Observed results

| Object file | Symbol | Meaning |
| ----------- | ------ | ------- |
| `caller.o` | `U my_func` | The C caller needs a symbol named exactly `my_func`. |
| `mangled.o` | `T _Z7my_funci` | The C++ definition was mangled, so it does not match. |
| `unmangled.o` | `T my_func` | `extern "C"` produced the plain name the caller expects. |

- `make test_fail` stops with `undefined reference to 'my_func'`.
- `make test_ok` links cleanly, and the resulting program exits with status `0`.

Note that linking with `g++` instead of `gcc` does **not** fix the failure. The
linker still compares exact symbol names; the compiler used to invoke the linker
is irrelevant.

### Takeaway

Any C++ function that is called from C must be declared `extern "C"` (in the C++
definition and in the C header/declaration). This disables name mangling so both
compilers agree on the exact linker symbol name.

---

## Experiment 01: C vs. C++ Template Assembly

**Directory:** [`experiments/01_c_vs_cpp_asm/`](../experiments/01_c_vs_cpp_asm/)

**Files:** [`slot_c.c`](../experiments/01_c_vs_cpp_asm/slot_c.c) ·
[`slot_cpp.cpp`](../experiments/01_c_vs_cpp_asm/slot_cpp.cpp) ·
[`slot_c.s`](../experiments/01_c_vs_cpp_asm/slot_c.s) ·
[`slot_cpp.s`](../experiments/01_c_vs_cpp_asm/slot_cpp.s)

### The question

Does using a C++ template for a fixed-size ring buffer cost anything at runtime
compared with a plain C `struct`? Both versions perform the same write into a
1024-element `uint64_t` buffer.

### Background

The C version uses a `struct` with a fixed array. The C++ version uses a
`template <typename T, std::size_t N>` that is instantiated as
`RingCpp<uint64_t, 1024>`. Because the template arguments are known at compile
time, the compiler can generate a concrete function for that exact type and size.

The index is masked with `idx & 1023`. Since `1024` is a power of two, this is a
fast way to compute `idx % 1024` and keep the index inside the buffer. The mask
also lets the compiler avoid a division instruction.

`-S` asks the compiler to emit assembly instead of an object file, so the two
outputs can be compared directly. `-O3` enables aggressive optimisation.

### Reproduce it

```sh
gcc -O3 -S slot_c.c -o slot_c.s
g++ -std=c++20 -O3 -S slot_cpp.cpp -o slot_cpp.s
```

Then compare the generated functions:

```sh
grep -A4 '^write_c:' slot_c.s
grep -A4 '^wirte_cpp:' slot_cpp.s
```

> **Note:** the C++ function is spelled `wirte_cpp` in the source file (a typo for
> `write_cpp`). The assembly label matches the source spelling.

### Observed assembly

Both `write_c` and `wirte_cpp` compile to exactly the same three instructions:

```asm
andl    $1023, %esi        # idx &= 1023  (equivalent to idx % 1024)
movq    %rdx, (%rdi,%rsi,8) # r->buf[idx] = val  (8 bytes per uint64_t)
ret
```

The arguments arrive in the standard x86-64 registers: `%rdi` is the pointer to
the ring buffer, `%esi` is the index, and `%rdx` is the value to store. The
`(%rdi,%rsi,8)` addressing mode computes `rdi + rsi * 8`, i.e. the address of
`buf[idx]`.

### Takeaway

Compile-time templates are a zero-cost abstraction here. Once instantiated, the
C++ template produces the same machine code as the equivalent C `struct`: no
extra instructions, no indirection, and no runtime overhead. The template only
affects how the code is written and type-checked, not how it runs.
