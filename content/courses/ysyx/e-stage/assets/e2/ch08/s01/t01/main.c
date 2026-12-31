#include <stdio.h>

int main(void)
{
    int a[5] = { 4, 3, 2, 1 };
    int b[5];
    for (int i = 0; i < 5; i++)
        b[i] = a[i];
    return 0;
}