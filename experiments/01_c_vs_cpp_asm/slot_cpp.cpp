#include <cstdint>
#include <cstddef>

template <typename T, std::size_t N>
struct RingCpp{
	T buf[N];
};

extern "C" void wirte_cpp(RingCpp<uint64_t , 1024> *r , std::size_t idx , uint64_t val){
	r->buf[idx & 1023] = val;
}
