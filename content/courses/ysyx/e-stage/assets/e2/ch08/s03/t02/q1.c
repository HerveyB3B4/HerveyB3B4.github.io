#include <stdio.h>

#define N 4

int a[N] = { 1, 2, 3, 4 };

void swap(int *x, int *y)
{
    int t = *x;
    *x = *y;
    *y = t;
}

void permute(int a[], int n, int start)
{
    int i;

    if (start == n) {
        for (i = 0; i < n; i++)
            printf("%d ", a[i]);
        printf("\n");
        return;
    }

    for (i = start; i < n; i++) {
        swap(&a[start], &a[i]);
        permute(a, n, start + 1);
        swap(&a[start], &a[i]);
    }
}

int main(void)
{
    permute(a, N, 0);
    return 0;
}