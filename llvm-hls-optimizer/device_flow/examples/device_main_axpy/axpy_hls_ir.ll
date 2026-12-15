source_filename = "axpy.cu"



define dso_local  void @__cuda_kernel(i32 noundef %iterx, ptr noundef %0, ptr noundef %1) alwaysinline #0 {
  %3 = alloca ptr, align 8
  %4 = alloca ptr, align 8
  %5 = alloca float, align 4
  store ptr %0, ptr %3, align 8
  store ptr %1, ptr %4, align 8
  store float 2.000000e+00, ptr %5, align 4
  %6 = load ptr, ptr %3, align 8
  %8 = zext i32 %iterx to i64
  %9 = getelementptr inbounds nuw float, ptr %6, i64 %8
  %10 = load float, ptr %9, align 4
  %11 = fmul contract float 2.000000e+00, %10
  %12 = load ptr, ptr %4, align 8
  %14 = zext i32 %iterx to i64
  %15 = getelementptr inbounds nuw float, ptr %12, i64 %14
  store float %11, ptr %15, align 4
  ret void
}



!llvm.ident = !{!3, !4}

!3 = !{!"clang version 23.0.0git (https://github.com/llvm/llvm-project.git 84edb835557aef48bf7c1b2116a055938598d01d)"}
!4 = !{!"clang version 3.8.0 (tags/RELEASE_380/final)"}
!5 = !{i32 2, i32 0}
