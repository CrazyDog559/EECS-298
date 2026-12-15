#include <cstdint>
#include <cstring>
#include <fcntl.h>
#include <unistd.h>
#include <sys/mman.h>

#ifdef INCLUDE_CUDA_STUB
// For testing
#include <cuda_types.h>
#else
// Include types from CUDA SDK
// note that functions are already declared in the host .ll files
// @unimplemented
#endif

// Align to the next byte boundary given by align
#define ALIGN_UPTO_BYTE(align, n) (((n) + ((align) - 1)) & ~((align) - 1))

// Function definitions matching a subset of CUDA calls that will transparently
// communicate with PL rather than a CUDA device. The current protocol is
// memory-mapped AXI4, targeting the AMD Zync UltraScale+ platform.

namespace cuda2axi {
// Singleton class for AXI memory mapping
struct AxiMem {
    static AxiMem* getInstance() {
        if (instance == nullptr)
            instance = new AxiMem;

        return instance;
    }

    void* alloc(size_t size) {
        const size_t alignedSize = ALIGN_UPTO_BYTE(BYTE_ALIGNMENT, size);

        if ((usedBytes + alignedSize) > totalBytes)
            return nullptr; // no space

        // Start allocation on next 4 byte boundary
        uint8_t* start =
            (uint8_t*) ALIGN_UPTO_BYTE(BYTE_ALIGNMENT, (uintptr_t) allocEnd + 1);

        allocEnd += alignedSize;
        usedBytes += alignedSize;
        return start;
    }

    void free(void* ptr) {
        // @unimplemented
    }

private:
    AxiMem() : totalBytes(0), usedBytes(0) {
        int fd = open("/dev/mem", O_RDWR);
        // @unimplemented error handling

        axiBegin = (uint8_t*) mmap(
            nullptr,
            AXI_MEM_SIZE_BYTES,
            PROT_READ | PROT_WRITE,
            MAP_SHARED,
            fd,
            AXI_MEM_ADDR
        );

        // Ensure start of allocations is aligned to 4 byte boundary 
        axiBegin = (uint8_t*) ALIGN_UPTO_BYTE(BYTE_ALIGNMENT, (uintptr_t) axiBegin);

        close(fd);
        allocEnd = axiBegin; // nothing allocated yet

        totalBytes = AXI_MEM_SIZE_BYTES;
        axiEnd = axiBegin + totalBytes;
    }

    ~AxiMem() {
        munmap(axiBegin, totalBytes);
        delete instance;
    }

    AxiMem(const AxiMem&) { /* disallow copying */ }
   
    // Single instance of this class
    static AxiMem* instance;

    // AXI memory address
    // @todo Set both from datasheet
    static const uintptr_t AXI_MEM_ADDR = 0;
    static const size_t AXI_MEM_SIZE_BYTES = 1024;

    // Byte alignment for allocations
    static constexpr uint8_t BYTE_ALIGNMENT = 4;

    // Memory address where AXI mapping begins
    uint8_t* axiBegin;
    // Memory address where AXI mapping ends 
    uint8_t* axiEnd;
    // Pointer end of allocation region: one block past end of last allocation 
    uint8_t* allocEnd;

    // Total bytes in AXI mapping
    size_t totalBytes;
    // Number of bytes allocated to user allocations
    size_t usedBytes;
};

// Initializer for singleton instance of AxiMem class
AxiMem* AxiMem::instance = nullptr;

} // namespace cuda2axi

using cuda2axi::AxiMem;

extern "C"
cudaError_t cudaMalloc(void** ptr, size_t size)
{
    *ptr = AxiMem::getInstance()->alloc(size);
    return ptr ? cudaSuccess : cudaErrorMemoryAllocation;
}

extern "C"
cudaError_t cudaFree(void* ptr)
{
    AxiMem::getInstance()->free(ptr);
    return cudaSuccess;
}

extern "C"
cudaError_t cudaMemcpy(void* dst, const void* src, size_t count, enum cudaMemcpyKind kind)
{
    // Because AXI is memory-mapped and pointers returned from cudaMalloc are within the AXI region,
    // this is just a regular memcpy.
    memcpy(dst, src, count);
    return cudaSuccess;
}

extern "C"
cudaError_t cudaMemset(void* ptr, int value, size_t count)
{
    // see cudaMemcpy for explanation
    memset(ptr, value, count);
    return cudaSuccess;
}

extern "C"
cudaError_t cudaDeviceSynchronize()
{
    // @todo Use a small lock in the AXI region that host will check when device is done writing
    // @unimplemented
    return cudaSuccess;
}

extern "C"
void cudaDeviceReset()
{
    // no-op (not supported)
}

extern "C"
int32_t cudaLaunchKernel(void* ptr, int64_t a, int32_t b, int64_t c, int32_t d, void* ptr2, int64_t e, void* ptr3)
{
    // no-op
    return 0;
}

extern "C"
int32_t __cudaPushCallConfiguration(int64_t a, int32_t b, int64_t c, int32_t d, int64_t e, void* ptr)
{
    // no-op
    return 0;
}

extern "C"
int32_t __cudaPopCallConfiguration(void* ptr, void* ptr2, void* ptr3, void* ptr4)
{
    // no-op
    return 0;
}
