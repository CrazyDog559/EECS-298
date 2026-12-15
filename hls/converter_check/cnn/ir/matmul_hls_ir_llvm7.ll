; Converter output for matmul, rewritten for LLVM 7 syntax by tools/to_llvm7.py
source_filename = "matmul_dev.cu"

; Function Attrs: alwaysinline
define dso_local void @__cuda_kernel(i32 %iterx, float*, float*, float*) #0 {
  %4 = alloca float*, align 8
  %5 = alloca float*, align 8
  %6 = alloca float*, align 8
  %7 = alloca i32, align 4
  %8 = alloca i32, align 4
  %9 = alloca float, align 4
  %10 = alloca i32, align 4
  store float* %0, float** %4, align 8
  store float* %1, float** %5, align 8
  store float* %2, float** %6, align 8
  %11 = udiv i32 %iterx, 16
  store i32 %11, i32* %7, align 4
  %12 = urem i32 %iterx, 16
  store i32 %12, i32* %8, align 4
  store float 0.000000e+00, float* %9, align 4
  store i32 0, i32* %10, align 4
  br label %13

; <label>:13:                                               ; preds = %36, %3
  %14 = load i32, i32* %10, align 4
  %15 = icmp slt i32 %14, 16
  br i1 %15, label %16, label %39

; <label>:16:                                               ; preds = %13
  %17 = load float*, float** %4, align 8
  %18 = load i32, i32* %7, align 4
  %19 = mul nsw i32 %18, 16
  %20 = load i32, i32* %10, align 4
  %21 = add nsw i32 %19, %20
  %22 = sext i32 %21 to i64
  %23 = getelementptr inbounds float, float* %17, i64 %22
  %24 = load float, float* %23, align 4
  %25 = load float*, float** %5, align 8
  %26 = load i32, i32* %10, align 4
  %27 = mul nsw i32 %26, 16
  %28 = load i32, i32* %8, align 4
  %29 = add nsw i32 %27, %28
  %30 = sext i32 %29 to i64
  %31 = getelementptr inbounds float, float* %25, i64 %30
  %32 = load float, float* %31, align 4
  %33 = fmul contract float %24, %32
  %34 = load float, float* %9, align 4
  %35 = fadd contract float %34, %33
  store float %35, float* %9, align 4
  br label %36

; <label>:36:                                               ; preds = %16
  %37 = load i32, i32* %10, align 4
  %38 = add nsw i32 %37, 1
  store i32 %38, i32* %10, align 4
  br label %13

; <label>:39:                                               ; preds = %13
  %40 = load float, float* %9, align 4
  %41 = load float*, float** %6, align 8
  %42 = load i32, i32* %7, align 4
  %43 = mul nsw i32 %42, 16
  %44 = load i32, i32* %8, align 4
  %45 = add nsw i32 %43, %44
  %46 = sext i32 %45 to i64
  %47 = getelementptr inbounds float, float* %41, i64 %46
  store float %40, float* %47, align 4
  ret void
}

attributes #0 = { alwaysinline }


