#ifndef _EECS298_CUDA_HLS_AXI_MEM_RW_H
#define _EECS298_CUDA_HLS_AXI_MEM_RW_H

#include <cstddef> // for size_t

// Vitis HLS C++ implementation of AXI4 memory-mapped I/O for communicating with the PS

void axi_mem_read(void* dst, unsigned offset, size_t numBytes);
void axi_mem_write(void* src, unsigned offset, size_t numBytes);

#endif // _EECS298_CUDA_HLS_AXI_MEM_RW_H