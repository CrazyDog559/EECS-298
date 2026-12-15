; Converter output (examples/device_main_axpy/axpy_hls_ir.ll) rewritten by hand for LLVM 7 syntax:
; typed pointers (float*), no noundef, no nuw, values numbered in order. Same instructions otherwise.
source_filename = "axpy.cu"

define void @__cuda_kernel(i32 %iterx, float*, float*) #0 {
  %3 = alloca float*, align 8
  %4 = alloca float*, align 8
  %5 = alloca float, align 4
  store float* %0, float** %3, align 8
  store float* %1, float** %4, align 8
  store float 2.000000e+00, float* %5, align 4
  %6 = load float*, float** %3, align 8
  %7 = zext i32 %iterx to i64
  %8 = getelementptr inbounds float, float* %6, i64 %7
  %9 = load float, float* %8, align 4
  %10 = fmul contract float 2.000000e+00, %9
  %11 = load float*, float** %4, align 8
  %12 = zext i32 %iterx to i64
  %13 = getelementptr inbounds float, float* %11, i64 %12
  store float %10, float* %13, align 4
  ret void
}

attributes #0 = { alwaysinline }
