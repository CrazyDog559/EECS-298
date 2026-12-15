; ModuleID = 'conv2d-cuda-nvptx64-nvidia-cuda-sm_80.tmp.bc'
source_filename = "conv2d.cu"
target datalayout = "e-p6:32:32-i64:64-i128:128-i256:256-v16:16-v32:32-n16:32:64"
target triple = "nvptx64-nvidia-cuda"

%struct.__cuda_builtin_threadIdx_t = type { i8 }

@threadIdx = extern_weak dso_local addrspace(1) global %struct.__cuda_builtin_threadIdx_t, align 1

; Function Attrs: convergent mustprogress noinline norecurse nounwind optnone
define dso_local ptx_kernel void @_Z6conv2dPfS_S_S_(ptr noundef %0, ptr noundef %1, ptr noundef %2, ptr noundef %3) #0 {
  %5 = alloca ptr, align 8
  %6 = alloca ptr, align 8
  %7 = alloca ptr, align 8
  %8 = alloca ptr, align 8
  %9 = alloca i32, align 4
  %10 = alloca i32, align 4
  %11 = alloca i32, align 4
  %12 = alloca float, align 4
  %13 = alloca i32, align 4
  %14 = alloca i32, align 4
  %15 = alloca i32, align 4
  %16 = alloca i32, align 4
  %17 = alloca i32, align 4
  store ptr %0, ptr %5, align 8
  store ptr %1, ptr %6, align 8
  store ptr %2, ptr %7, align 8
  store ptr %3, ptr %8, align 8
  %18 = call noundef i32 @llvm.nvvm.read.ptx.sreg.tid.x()
  %19 = udiv i32 %18, 32
  store i32 %19, ptr %9, align 4
  %20 = call noundef i32 @llvm.nvvm.read.ptx.sreg.tid.x()
  %21 = urem i32 %20, 32
  store i32 %21, ptr %10, align 4
  store i32 0, ptr %11, align 4
  br label %22

22:                                               ; preds = %115, %4
  %23 = load i32, ptr %11, align 4
  %24 = icmp slt i32 %23, 8
  br i1 %24, label %25, label %118

25:                                               ; preds = %22
  %26 = load ptr, ptr %7, align 8
  %27 = load i32, ptr %11, align 4
  %28 = sext i32 %27 to i64
  %29 = getelementptr inbounds float, ptr %26, i64 %28
  %30 = load float, ptr %29, align 4
  store float %30, ptr %12, align 4
  store i32 0, ptr %13, align 4
  br label %31

31:                                               ; preds = %100, %25
  %32 = load i32, ptr %13, align 4
  %33 = icmp slt i32 %32, 3
  br i1 %33, label %34, label %103

34:                                               ; preds = %31
  store i32 0, ptr %14, align 4
  br label %35

35:                                               ; preds = %96, %34
  %36 = load i32, ptr %14, align 4
  %37 = icmp slt i32 %36, 3
  br i1 %37, label %38, label %99

38:                                               ; preds = %35
  store i32 0, ptr %15, align 4
  br label %39

39:                                               ; preds = %92, %38
  %40 = load i32, ptr %15, align 4
  %41 = icmp slt i32 %40, 3
  br i1 %41, label %42, label %95

42:                                               ; preds = %39
  %43 = load i32, ptr %9, align 4
  %44 = load i32, ptr %14, align 4
  %45 = add nsw i32 %43, %44
  %46 = sub nsw i32 %45, 1
  store i32 %46, ptr %16, align 4
  %47 = load i32, ptr %10, align 4
  %48 = load i32, ptr %15, align 4
  %49 = add nsw i32 %47, %48
  %50 = sub nsw i32 %49, 1
  store i32 %50, ptr %17, align 4
  %51 = load i32, ptr %16, align 4
  %52 = icmp sge i32 %51, 0
  br i1 %52, label %53, label %91

53:                                               ; preds = %42
  %54 = load i32, ptr %16, align 4
  %55 = icmp slt i32 %54, 32
  br i1 %55, label %56, label %91

56:                                               ; preds = %53
  %57 = load i32, ptr %17, align 4
  %58 = icmp sge i32 %57, 0
  br i1 %58, label %59, label %91

59:                                               ; preds = %56
  %60 = load i32, ptr %17, align 4
  %61 = icmp slt i32 %60, 32
  br i1 %61, label %62, label %91

62:                                               ; preds = %59
  %63 = load ptr, ptr %6, align 8
  %64 = load i32, ptr %11, align 4
  %65 = mul nsw i32 %64, 3
  %66 = load i32, ptr %13, align 4
  %67 = add nsw i32 %65, %66
  %68 = mul nsw i32 %67, 3
  %69 = load i32, ptr %14, align 4
  %70 = add nsw i32 %68, %69
  %71 = mul nsw i32 %70, 3
  %72 = load i32, ptr %15, align 4
  %73 = add nsw i32 %71, %72
  %74 = sext i32 %73 to i64
  %75 = getelementptr inbounds float, ptr %63, i64 %74
  %76 = load float, ptr %75, align 4
  %77 = load ptr, ptr %5, align 8
  %78 = load i32, ptr %13, align 4
  %79 = mul nsw i32 %78, 32
  %80 = load i32, ptr %16, align 4
  %81 = add nsw i32 %79, %80
  %82 = mul nsw i32 %81, 32
  %83 = load i32, ptr %17, align 4
  %84 = add nsw i32 %82, %83
  %85 = sext i32 %84 to i64
  %86 = getelementptr inbounds float, ptr %77, i64 %85
  %87 = load float, ptr %86, align 4
  %88 = fmul contract float %76, %87
  %89 = load float, ptr %12, align 4
  %90 = fadd contract float %89, %88
  store float %90, ptr %12, align 4
  br label %91

91:                                               ; preds = %62, %59, %56, %53, %42
  br label %92

92:                                               ; preds = %91
  %93 = load i32, ptr %15, align 4
  %94 = add nsw i32 %93, 1
  store i32 %94, ptr %15, align 4
  br label %39, !llvm.loop !7

95:                                               ; preds = %39
  br label %96

96:                                               ; preds = %95
  %97 = load i32, ptr %14, align 4
  %98 = add nsw i32 %97, 1
  store i32 %98, ptr %14, align 4
  br label %35, !llvm.loop !9

99:                                               ; preds = %35
  br label %100

100:                                              ; preds = %99
  %101 = load i32, ptr %13, align 4
  %102 = add nsw i32 %101, 1
  store i32 %102, ptr %13, align 4
  br label %31, !llvm.loop !10

103:                                              ; preds = %31
  %104 = load float, ptr %12, align 4
  %105 = load ptr, ptr %8, align 8
  %106 = load i32, ptr %11, align 4
  %107 = mul nsw i32 %106, 32
  %108 = load i32, ptr %9, align 4
  %109 = add nsw i32 %107, %108
  %110 = mul nsw i32 %109, 32
  %111 = load i32, ptr %10, align 4
  %112 = add nsw i32 %110, %111
  %113 = sext i32 %112 to i64
  %114 = getelementptr inbounds float, ptr %105, i64 %113
  store float %104, ptr %114, align 4
  br label %115

115:                                              ; preds = %103
  %116 = load i32, ptr %11, align 4
  %117 = add nsw i32 %116, 1
  store i32 %117, ptr %11, align 4
  br label %22, !llvm.loop !11

118:                                              ; preds = %22
  ret void
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare noundef range(i32 0, 1024) i32 @llvm.nvvm.read.ptx.sreg.tid.x() #1

attributes #0 = { convergent mustprogress noinline norecurse nounwind optnone "frame-pointer"="all" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="sm_80" "target-features"="+ptx88,+sm_80" "uniform-work-group-size"="true" }
attributes #1 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }

!llvm.module.flags = !{!0, !1, !2, !3}
!llvm.ident = !{!4, !5}
!nvvmir.version = !{!6}

!0 = !{i32 2, !"SDK Version", [2 x i32] [i32 12, i32 9]}
!1 = !{i32 1, !"wchar_size", i32 4}
!2 = !{i32 4, !"nvvm-reflect-ftz", i32 0}
!3 = !{i32 7, !"frame-pointer", i32 2}
!4 = !{!"clang version 22.1.8 (https://github.com/conda-forge/clangdev-feedstock 66fb15be8ee4a98395b9e8ea37dbe37fb6109601)"}
!5 = !{!"clang version 3.8.0 (tags/RELEASE_380/final)"}
!6 = !{i32 2, i32 0}
!7 = distinct !{!7, !8}
!8 = !{!"llvm.loop.mustprogress"}
!9 = distinct !{!9, !8}
!10 = distinct !{!10, !8}
!11 = distinct !{!11, !8}
