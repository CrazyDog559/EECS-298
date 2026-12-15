#include <cstdio>

volatile unsigned var2;

void func2() {
    var2 = 2;
    printf("%d\n", var2);
}
