#include <stdio.h>
#include <stdint.h>
#include <stddef.h>

struct RingC{
	uint64_t buf[1024];
};

void write_c(struct RingC *r , size_t idx, uint64_t val){
	r->buf[idx & 1023] = val;
}


