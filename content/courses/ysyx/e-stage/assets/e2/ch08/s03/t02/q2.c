#include <stdio.h>

#define N 4
#define M 2

int a[N] = { 1, 2, 3, 4 };

void swap(int *x, int *y)
{
    int t = *x;
    *x = *y;
    *y = t;
}

void permute(int a[], int n, int m, int start)
{
    int i;

    if (start == m) {
        for (i = 0; i < m; i++)
            printf("%d ", a[i]);
        printf("\n");
        return;
    }

    for (i = start; i < n; i++) {
        swap(&a[start], &a[i]);
        permute(a, n, m, start + 1);
        swap(&a[start], &a[i]);
    }
}

int main(void)
{
    permute(a, N, M, 0);
    return 0;
}