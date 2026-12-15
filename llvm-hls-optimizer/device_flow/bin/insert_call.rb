require 'yaml'

class CudaKernelCallInserter
  FN_NAME = "__cuda_kernel"
  DECL_MARKER = "DECL_CUDA_KERNEL_FN"
  CALL_MARKER = "CALL_CUDA_KERNEL_FN"

  def initialize(input_src, cfg)
    @output = input_src.dup
    @cfg = YAML.load_file cfg
  end

  def run
    insert_decl
    insert_call
  end

  def make_param_list
    param_list = []
    ["in_sizes", "out_sizes"].each do |s|
      @cfg[s].each do |param|
        param_list.append param['type'] + '*'
      end
    end

    param_list.join ", "
  end
  
  def insert_decl
    @output.sub! DECL_MARKER, "extern void #{FN_NAME}(uint32_t, #{make_param_list});"
  end

  def make_arg_list
    arg_list = ["iteration"]
    vals = {"in_sizes" => "in_vals", "out_sizes" => "out_vals"}

    ["in_sizes", "out_sizes"].each do |s|
      @cfg[s].each_with_index do |param, i|
        arg_list.append "(#{param['type']}*) args->#{vals[s]}[#{i}]"
      end
    end

    arg_list.join ", "
  end 

  def insert_call
    @output.sub! CALL_MARKER, "#{FN_NAME}(#{make_arg_list});"
  end
end

def run 
  File.open(ARGV[0], "r") do |in_file|
      File.open(ARGV[1], "w") do |out_file|
          out_file.write(CudaKernelCallInserter.new(in_file.read, ARGV[2]).run)
      end
  end
end

if __FILE__ == $0
  # ruby insert_call.rb <lib/src/device_main.cpp> <device_main.cpp> <args_info.yml>
  run 
end
