require 'yaml'

# Template file should contain:
# ------------------------------------------------------------
# extern struct __gpu_kernel_entry_args cuda_kernel_args_info;
#
# void __set_cuda_kernel_args_info()
# {
#     cuda_kernel_args_info.num_in_args = NUM_IN_ARGS;
#     cuda_kernel_args_info.num_out_args = NUM_OUT_ARGS;
#
# ------------------------------------------------------------
# Argument sizes and closing brace will be added.

class CudaArgInfoInserter
  STRUCT = "cuda_kernel_args_info"
  IN_SIZES = "in_sizes"
  OUT_SIZES = "out_sizes"
  INDENT = "\n    "

  def initialize(template, cfg)
    @output = template.dup
    @cfg = YAML.load_file cfg
  end

  def run
    set_num_in_args @cfg['num_in_args']
    set_num_out_args @cfg['num_out_args']
    set_sizes IN_SIZES, @cfg['in_sizes']
    set_sizes OUT_SIZES, @cfg['out_sizes']
    @output += "\n}"
    @output
  end

  def set_num_in_args(n)
    @output.sub! "NUM_IN_ARGS", n.to_s
  end

  def set_num_out_args(n)
    @output.sub! "NUM_OUT_ARGS", n.to_s
  end

  def make_set_size_statement(array_name, arg_num, count, type)
    "#{STRUCT}.#{array_name}[#{arg_num}] = #{count} * sizeof(#{type});"
  end

  def set_sizes(array_name, sizes)
    sizes.each_with_index do |size, i|
      @output += INDENT + make_set_size_statement(array_name, i, size['count'], size['type'])
    end
  end
end

def run 
  File.open(ARGV[0], "r") do |tmpl|
      File.open(ARGV[1], "w") do |output|
          output.write(CudaArgInfoInserter.new(tmpl.read, ARGV[2]).run)
      end
  end
end

if __FILE__ == $0
  # ruby insert_arg_info.rb <template_file> <output_file> <cfg_file_yml>
  run 
end