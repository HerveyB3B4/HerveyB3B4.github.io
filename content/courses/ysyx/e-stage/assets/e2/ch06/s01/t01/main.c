#include <stdlib.h>

int gcd(int a, int b)
{
    int tmp;
    while (b != 0) {
        tmp = a % b;
        a = b;
        b = tmp;
    }
    return abs(a);
}

int fib(int n)
{
    int a = 1, b = 1, i = 2, tmp;
    if (n <= 1)
        return 1;
    while (i <= n) {
        tmp = a + b;
        a = b;
        b = tmp;
        i++;
    }
    return b;
}