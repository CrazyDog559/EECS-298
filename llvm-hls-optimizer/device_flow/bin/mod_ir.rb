class LlvmIrText
  attr_reader :text

  def initialize(ir_text)
    @text = ir_text
  end

  def remove_lines_w!(token)
    @text = @text.lines.reject { |l| l.include?(token) }.join
  end

  def remove_all!(token)
    @text.gsub! token, "" 
  end

  def replace!(cur, replacement)
    @text.sub! cur, replacement 
  end 

  def replace_all!(cur, replacement)
    @text.gsub! cur, replacement
  end

  def select_lines(token)
    line = @text.lines.select { |l| l.include?(token) }
  end

  def insert_in_line!(line_marker, pos_marker, new_text)
    lines = select_lines(line_marker).each do |line|
      pos = line.index(pos_marker) + 1
      replace!(line.dup, line.insert(pos, new_text))
    end
  end

  def append!(line)
    @text += line
  end
end

class CudaTranslator
  def initialize(cuda_llvm_ir_text)
    @ir = LlvmIrText.new cuda_llvm_ir_text
  end

  def translate
    remove_target
    remove_attrs
    remove_metadata
    remove_decls
    modify_kernel_fn_decl
    replace_tidx_calls
    @ir.text
  end

  def remove_target
    @ir.remove_lines_w! "target datalayout"
    @ir.remove_lines_w! "target triple"
  end

  def remove_attrs
    @ir.remove_lines_w! "sm_80"
    @ir.remove_lines_w! "memory(none)"
    @ir.remove_lines_w! "Attrs"
    # LLVM will ignore undefined attributes on function declarations, i.e., #0
  end

  def remove_metadata
    @ir.remove_lines_w! "nvmm"
    @ir.remove_lines_w! "nvvm-reflect-ftz"
    @ir.remove_lines_w! "frame-pointer"
    @ir.remove_lines_w! "!nvvmir.version"
    @ir.remove_lines_w! "SDK Version"
    @ir.remove_lines_w! "!llvm.module.flags"
  end

  def remove_decls
    @ir.remove_lines_w! "__cuda_builtin_threadIdx_t"
  end

  def insert_iter_arg
    @ir.insert_in_line! "ptx_kernel", "(", "i32 noundef %iterx, "
  end

  def rename_kernel_fn
    decl_line = @ir.select_lines("ptx_kernel")[0]
    fn_name = /@[a-zA-Z0-9_-]+/.match(decl_line).to_s[1..]
    @ir.replace_all! fn_name, "__cuda_kernel"
  end

  def always_inline_kernel_fn
    @ir.insert_in_line! "ptx_kernel", ")", " alwaysinline"  
  end

  def modify_kernel_fn_decl
    insert_iter_arg
    rename_kernel_fn
    always_inline_kernel_fn
    @ir.remove_all! "ptx_kernel"
  end

  def replace_tidx_calls
    fn_name = "@llvm.nvvm.read.ptx.sreg.tid.x()"
    call_lines = @ir.select_lines "call noundef i32 #{fn_name}"
    call_ret_regs = []

    call_lines.each do |call_line|
      call_ret_regs.push(/%[0-9]+/.match(/%[0-9]+.=/.match(call_line).to_s).to_s)
    end

    call_ret_regs.each do |reg|
      @ir.replace_all! reg, "%iterx"
    end

    @ir.remove_lines_w! fn_name
  end
end

def translate
  File.open(ARGV[0], "r") do |in_file|
      File.open(ARGV[1], "w") do |out_file|
          out_file.write(CudaTranslator.new(in_file.read).translate)
      end
  end
end

if __FILE__ == $0
  # ruby mod_ir.rb <input_ll_file> <output_ll_file>
  translate
end
