# Systems & C++20 Lab Experiments Log


## Experiment 01a: C++ Name Mangling & `extern "C"` ([`01a_c_vs_ccp_funname/`](../experiments/01a_c_vs_ccp_funname/))

- **Files:** [`caller.c`](../experiments/01a_c_vs_ccp_funname/caller.c) | [`mangled.cpp`](../experiments/01a_c_vs_ccp_funname/mangled.cpp) | [`unmangled.cpp`](../experiments/01a_c_vs_ccp_funname/unmangled.cpp) | [`Makefile`](../experiments/01a_c_vs_ccp_funname/Makefile)

- **Hypothesis:** Without `extern "C"`, `g++` encodes parameter types into the function symbol name in the `.o` file, causing a C caller (`gcc`) to fail at link time with `undefined reference`.

- **Inspect & Build Commands:**

  - `make symbols` (`nm -g mangled.o unmangled.o caller.o`)

  - `make test_fail` (`g++ caller.o mangled.o -o test_fail`)

  - `make test_ok` (`g++ caller.o unmangled.o -o test_ok`)

- **Observed Results:**

  - `caller.o`: `U my_func` (undefined symbol requested by C caller)

  - `mangled.o`: `T _Z7my_funci` (`make test_fail` aborts with `undefined reference to 'my_func'`)

  - `unmangled.o`: `T my_func` (`make test_ok` links cleanly and exits `0`)

- **Takeaway:** Any C++ function called from C must use `extern "C"` to disable name mangling so both compilers agree on the exact linker symbol name.


---


## Experiment 01: C vs. C++ Template Assembly ([`01_c_vs_cpp_asm/`](../experiments/01_c_vs_cpp_asm/))

- **Files:** [`slot_c.c`](../experiments/01_c_vs_cpp_asm/slot_c.c) | [`slot_cpp.cpp`](../experiments/01_c_vs_cpp_asm/slot_cpp.cpp) | [`slot_c.s`](../experiments/01_c_vs_cpp_asm/slot_c.s) | [`slot_cpp.s`](../experiments/01_c_vs_cpp_asm/slot_cpp.s)

- **Hypothesis:** A C++ `template <typename T, std::size_t N>` indexing `buf[idx & 1023]` compiles down to the exact same CPU assembly instructions as a plain C `struct` at `-O3`.

- **Build Commands:**

  - `gcc -O3 -S slot_c.c -o slot_c.s`

  - `g++ -std=c++20 -O3 -S slot_cpp.cpp -o slot_cpp.s`

- **Observed Assembly (`write_c` and `write_cpp`):**

        andl    $1023, %esi
        movq    %rdx, (%rdi,%rsi,8)
        ret

- **Takeaway:** Compile-time templates generate specialized code with zero extra instructions or runtime overhead over C.
