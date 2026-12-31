#include <stdio.h>

int main(void)
{
    int i = 1, count = 0;
    while (i <= 100) {
        if (i % 10 == 9)
            count++;
        if (i / 10 % 10 == 9)
            count++;
        i++;
    }
    printf("The digit 9 appears %d times from 1 to 100.\n", count);
    return 0;
}