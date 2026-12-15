#include <cstdio>

volatile unsigned var;

void func() {
    var = 1;
    printf("%d\n", var);
}
