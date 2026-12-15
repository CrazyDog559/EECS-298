; ModuleID = 'axpy_hls_ir.ll'
source_filename = "axpy.cu"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

; Function Attrs: alwaysinline
define dso_local void @__cuda_kernel(i32 noundef %iterx, ptr noundef %0, ptr noundef %1) #0 {
  %3 = alloca ptr, align 8
  %4 = alloca ptr, align 8
  %5 = alloca float, align 4
  store ptr %0, ptr %3, align 8
  store ptr %1, ptr %4, align 8
  store float 2.000000e+00, ptr %5, align 4
  %6 = load ptr, ptr %3, align 8
  %7 = zext i32 %iterx to i64
  %8 = getelementptr inbounds nuw float, ptr %6, i64 %7
  %9 = load float, ptr %8, align 4
  %10 = fmul contract float 2.000000e+00, %9
  %11 = load ptr, ptr %4, align 8
  %12 = zext i32 %iterx to i64
  %13 = getelementptr inbounds nuw float, ptr %11, i64 %12
  store float %10, ptr %13, align 4
  ret void
}

attributes #0 = { alwaysinline }

!llvm.ident = !{!0, !1}

!0 = !{!"clang version 23.0.0git (https://github.com/llvm/llvm-project.git 84edb835557aef48bf7c1b2116a055938598d01d)"}
!1 = !{!"clang version 3.8.0 (tags/RELEASE_380/final)"}
