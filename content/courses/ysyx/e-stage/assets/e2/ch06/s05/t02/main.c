#include <stdio.h>
#include <stdlib.h>

void diamond(int n, char c)
{
    int i, j, tabs, count;
    if (n % 2 == 0) {
        printf("Error: n must be odd.\n");
        return;
    }
    for (i = 0; i < n; i++) {
        tabs = abs(i - n / 2);
        for (j = 0; j < tabs; j++)
            printf("\t");
        count = n - 2 * tabs;
        for (j = 0; j < count; j++) {
            printf("%c", c);
            if (j < count - 1)
                printf("\t");
        }
        printf("\n");
    }
}

int main(void)
{
    diamond(3, '*');
    printf("\n");
    diamond(5, '+');
    printf("\n");
    diamond(4, '#');
    return 0;
}