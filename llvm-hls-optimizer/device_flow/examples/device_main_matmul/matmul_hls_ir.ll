source_filename = "matmul.cu"



define dso_local  void @__cuda_kernel(i32 noundef %iterx, ptr noundef %0, ptr noundef %1, ptr noundef %2) alwaysinline #0 {
  %4 = alloca ptr, align 8
  %5 = alloca ptr, align 8
  %6 = alloca ptr, align 8
  %7 = alloca i32, align 4
  %8 = alloca i32, align 4
  %9 = alloca float, align 4
  %10 = alloca i32, align 4
  store ptr %0, ptr %4, align 8
  store ptr %1, ptr %5, align 8
  store ptr %2, ptr %6, align 8
  %12 = udiv i32 %iterx, 16
  store i32 %12, ptr %7, align 4
  %14 = urem i32 %iterx, 16
  store i32 %14, ptr %8, align 4
  store float 0.000000e+00, ptr %9, align 4
  store i32 0, ptr %10, align 4
  br label %15

15:                                               ; preds = %38, %3
  %16 = load i32, ptr %10, align 4
  %17 = icmp slt i32 %16, 16
  br i1 %17, label %18, label %41

18:                                               ; preds = %15
  %19 = load ptr, ptr %4, align 8
  %20 = load i32, ptr %7, align 4
  %21 = mul nsw i32 %20, 16
  %22 = load i32, ptr %10, align 4
  %23 = add nsw i32 %21, %22
  %24 = sext i32 %23 to i64
  %25 = getelementptr inbounds float, ptr %19, i64 %24
  %26 = load float, ptr %25, align 4
  %27 = load ptr, ptr %5, align 8
  %28 = load i32, ptr %10, align 4
  %29 = mul nsw i32 %28, 16
  %30 = load i32, ptr %8, align 4
  %31 = add nsw i32 %29, %30
  %32 = sext i32 %31 to i64
  %33 = getelementptr inbounds float, ptr %27, i64 %32
  %34 = load float, ptr %33, align 4
  %35 = fmul contract float %26, %34
  %36 = load float, ptr %9, align 4
  %37 = fadd contract float %36, %35
  store float %37, ptr %9, align 4
  br label %38

38:                                               ; preds = %18
  %39 = load i32, ptr %10, align 4
  %40 = add nsw i32 %39, 1
  store i32 %40, ptr %10, align 4
  br label %15, !llvm.loop !7

41:                                               ; preds = %15
  %42 = load float, ptr %9, align 4
  %43 = load ptr, ptr %6, align 8
  %44 = load i32, ptr %7, align 4
  %45 = mul nsw i32 %44, 16
  %46 = load i32, ptr %8, align 4
  %47 = add nsw i32 %45, %46
  %48 = sext i32 %47 to i64
  %49 = getelementptr inbounds float, ptr %43, i64 %48
  store float %42, ptr %49, align 4
  ret void
}



!llvm.ident = !{!4, !5}

!1 = !{i32 1, !"wchar_size", i32 4}
!4 = !{!"clang version 22.1.8 (https://github.com/conda-forge/clangdev-feedstock 66fb15be8ee4a98395b9e8ea37dbe37fb6109601)"}
!5 = !{!"clang version 3.8.0 (tags/RELEASE_380/final)"}
!6 = !{i32 2, i32 0}
!7 = distinct !{!7, !8}
!8 = !{!"llvm.loop.mustprogress"}
