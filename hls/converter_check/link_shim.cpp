// main.cpp declares __cuda_kernel with C++ linkage; the converter IR defines it with C linkage.
// This forwards the C++ name to the C symbol. The real fix is extern "C" in device_main.cpp.
#include <cstdint>
#ifdef __APPLE__
extern "C" void converter_kernel(uint32_t, float*, float*) __asm__("___cuda_kernel");
#else
extern "C" void converter_kernel(uint32_t, float*, float*) __asm__("__cuda_kernel");
#endif
void __cuda_kernel(uint32_t i, float* x, float* y) { converter_kernel(i, x, y); }
