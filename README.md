# CUDA to Vitis HLS Flow for Deep Learning on AMD KR260

EECS 298 (Deep Learning Accelerator Design), UC Irvine, Fall 2026. This is a four-person team project. The code
here is a snapshot of the team's repository, combining its branches.

| Folder | Contents |
|--------|----------|
| [project_proposal](project_proposal) | [Submitted proposal (PDF)](project_proposal/project_proposal.pdf) and an early LaTeX draft |
| [final_report](final_report) | [Final report (PDF)](final_report/final_report.pdf) |
| [cuda](cuda/README.md) | CUDA kernels and toolchain setup |
| [hls](hls/README.md) | Hand-written Vitis HLS baseline, converter checks, synthesis results |
| [llvm-hls-optimizer](llvm-hls-optimizer/README.md) | Converter from CUDA LLVM IR to HLS |
| [xilinx-llvm-build](xilinx-llvm-build/README.md) | Xilinx HLS to LLVM IR build |

The preprocessed CUDA files (`*.cui`) are left out because they contain expanded NVIDIA SDK headers. Clang
generates them again when it compiles the matching `.cu` file with `-save-temps`.
