#include <stdio.h>

int main(void)
{
    int x, n;
    x = 17;
    n = 4;
    printf("ceil(%d / %d) = %d\n", x, n, (x + n - 1) / n);
    x = 16;
    n = 4;
    printf("ceil(%d / %d) = %d\n", x, n, (x + n - 1) / n);
    return 0;
}