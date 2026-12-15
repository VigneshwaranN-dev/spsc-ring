CC = gcc
CXX = g++
CXXFLAGS = -std=c++20 -Wall -Wextra
CFLAGS = -Wall -Wextra


mangled.o: mangled.cpp
		$(CXX) $(CXXFLAGS) -c $< -o $@

unmangled.o: unmangled.cpp
		$(CXX) $(CXXFLAGS) -c $< -o $@

caller.o: caller.c
	$(CC) $(CFLAGS) -c $< -o $@

symbols: mangled.o unmangled.o caller.o
	nm -g $^

clean:
	rm -f *.o test_ok test_fail

test_ok: caller.o unmangled.o
	$(CXX) $^ -o $@

test_fail: caller.o mangled.o
	$(CXX) $^ -o $@

.PHONY: symbols clean
