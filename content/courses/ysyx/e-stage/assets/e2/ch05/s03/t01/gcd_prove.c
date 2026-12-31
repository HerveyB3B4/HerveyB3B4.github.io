#include <stdlib.h>

int gcd(int a, int b)
{
    if (b == 0)
        return abs(a);
    return a % b == 0 ? abs(b) : gcd(b, a % b);
}