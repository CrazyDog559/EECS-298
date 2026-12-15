CXX=clang++

main: main.ll func.ll func2.cpp 
	$(CXX) -o $@ $^

%.ll: %.cpp
	$(CXX) -S -emit-llvm $^

clean:
	rm main *.ll
