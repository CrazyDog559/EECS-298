; ModuleID = 'axpy_dev.cu'
source_filename = "axpy_dev.cu"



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



!llvm.ident = !{!4}

!0 = !{i32 7, !"Dwarf Version", i32 2}
!1 = !{i32 1, !"wchar_size", i32 4}
!4 = !{!"clang version 22.1.8 (RESF 22.1.8-2.module+el8.10.0+40421+351ab829)"}
