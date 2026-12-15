; Converter output for conv2d, rewritten for LLVM 7 syntax by tools/to_llvm7.py
source_filename = "conv2d_dev.cu"

; Function Attrs: alwaysinline
define dso_local void @__cuda_kernel(i32 %iterx, float*, float*, float*, float*) #0 {
  %5 = alloca float*, align 8
  %6 = alloca float*, align 8
  %7 = alloca float*, align 8
  %8 = alloca float*, align 8
  %9 = alloca i32, align 4
  %10 = alloca i32, align 4
  %11 = alloca i32, align 4
  %12 = alloca float, align 4
  %13 = alloca i32, align 4
  %14 = alloca i32, align 4
  %15 = alloca i32, align 4
  %16 = alloca i32, align 4
  %17 = alloca i32, align 4
  store float* %0, float** %5, align 8
  store float* %1, float** %6, align 8
  store float* %2, float** %7, align 8
  store float* %3, float** %8, align 8
  %18 = udiv i32 %iterx, 32
  store i32 %18, i32* %9, align 4
  %19 = urem i32 %iterx, 32
  store i32 %19, i32* %10, align 4
  store i32 0, i32* %11, align 4
  br label %20

; <label>:20:                                               ; preds = %113, %4
  %21 = load i32, i32* %11, align 4
  %22 = icmp slt i32 %21, 8
  br i1 %22, label %23, label %116

; <label>:23:                                               ; preds = %20
  %24 = load float*, float** %7, align 8
  %25 = load i32, i32* %11, align 4
  %26 = sext i32 %25 to i64
  %27 = getelementptr inbounds float, float* %24, i64 %26
  %28 = load float, float* %27, align 4
  store float %28, float* %12, align 4
  store i32 0, i32* %13, align 4
  br label %29

; <label>:29:                                               ; preds = %98, %23
  %30 = load i32, i32* %13, align 4
  %31 = icmp slt i32 %30, 3
  br i1 %31, label %32, label %101

; <label>:32:                                               ; preds = %29
  store i32 0, i32* %14, align 4
  br label %33

; <label>:33:                                               ; preds = %94, %32
  %34 = load i32, i32* %14, align 4
  %35 = icmp slt i32 %34, 3
  br i1 %35, label %36, label %97

; <label>:36:                                               ; preds = %33
  store i32 0, i32* %15, align 4
  br label %37

; <label>:37:                                               ; preds = %90, %36
  %38 = load i32, i32* %15, align 4
  %39 = icmp slt i32 %38, 3
  br i1 %39, label %40, label %93

; <label>:40:                                               ; preds = %37
  %41 = load i32, i32* %9, align 4
  %42 = load i32, i32* %14, align 4
  %43 = add nsw i32 %41, %42
  %44 = sub nsw i32 %43, 1
  store i32 %44, i32* %16, align 4
  %45 = load i32, i32* %10, align 4
  %46 = load i32, i32* %15, align 4
  %47 = add nsw i32 %45, %46
  %48 = sub nsw i32 %47, 1
  store i32 %48, i32* %17, align 4
  %49 = load i32, i32* %16, align 4
  %50 = icmp sge i32 %49, 0
  br i1 %50, label %51, label %89

; <label>:51:                                               ; preds = %40
  %52 = load i32, i32* %16, align 4
  %53 = icmp slt i32 %52, 32
  br i1 %53, label %54, label %89

; <label>:54:                                               ; preds = %51
  %55 = load i32, i32* %17, align 4
  %56 = icmp sge i32 %55, 0
  br i1 %56, label %57, label %89

; <label>:57:                                               ; preds = %54
  %58 = load i32, i32* %17, align 4
  %59 = icmp slt i32 %58, 32
  br i1 %59, label %60, label %89

; <label>:60:                                               ; preds = %57
  %61 = load float*, float** %6, align 8
  %62 = load i32, i32* %11, align 4
  %63 = mul nsw i32 %62, 3
  %64 = load i32, i32* %13, align 4
  %65 = add nsw i32 %63, %64
  %66 = mul nsw i32 %65, 3
  %67 = load i32, i32* %14, align 4
  %68 = add nsw i32 %66, %67
  %69 = mul nsw i32 %68, 3
  %70 = load i32, i32* %15, align 4
  %71 = add nsw i32 %69, %70
  %72 = sext i32 %71 to i64
  %73 = getelementptr inbounds float, float* %61, i64 %72
  %74 = load float, float* %73, align 4
  %75 = load float*, float** %5, align 8
  %76 = load i32, i32* %13, align 4
  %77 = mul nsw i32 %76, 32
  %78 = load i32, i32* %16, align 4
  %79 = add nsw i32 %77, %78
  %80 = mul nsw i32 %79, 32
  %81 = load i32, i32* %17, align 4
  %82 = add nsw i32 %80, %81
  %83 = sext i32 %82 to i64
  %84 = getelementptr inbounds float, float* %75, i64 %83
  %85 = load float, float* %84, align 4
  %86 = fmul contract float %74, %85
  %87 = load float, float* %12, align 4
  %88 = fadd contract float %87, %86
  store float %88, float* %12, align 4
  br label %89

; <label>:89:                                               ; preds = %60, %57, %54, %51, %40
  br label %90

; <label>:90:                                               ; preds = %89
  %91 = load i32, i32* %15, align 4
  %92 = add nsw i32 %91, 1
  store i32 %92, i32* %15, align 4
  br label %37

; <label>:93:                                               ; preds = %37
  br label %94

; <label>:94:                                               ; preds = %93
  %95 = load i32, i32* %14, align 4
  %96 = add nsw i32 %95, 1
  store i32 %96, i32* %14, align 4
  br label %33

; <label>:97:                                               ; preds = %33
  br label %98

; <label>:98:                                               ; preds = %97
  %99 = load i32, i32* %13, align 4
  %100 = add nsw i32 %99, 1
  store i32 %100, i32* %13, align 4
  br label %29

; <label>:101:                                              ; preds = %29
  %102 = load float, float* %12, align 4
  %103 = load float*, float** %8, align 8
  %104 = load i32, i32* %11, align 4
  %105 = mul nsw i32 %104, 32
  %106 = load i32, i32* %9, align 4
  %107 = add nsw i32 %105, %106
  %108 = mul nsw i32 %107, 32
  %109 = load i32, i32* %10, align 4
  %110 = add nsw i32 %108, %109
  %111 = sext i32 %110 to i64
  %112 = getelementptr inbounds float, float* %103, i64 %111
  store float %102, float* %112, align 4
  br label %113

; <label>:113:                                              ; preds = %101
  %114 = load i32, i32* %11, align 4
  %115 = add nsw i32 %114, 1
  store i32 %115, i32* %11, align 4
  br label %20

; <label>:116:                                              ; preds = %20
  ret void
}

attributes #0 = { alwaysinline }


