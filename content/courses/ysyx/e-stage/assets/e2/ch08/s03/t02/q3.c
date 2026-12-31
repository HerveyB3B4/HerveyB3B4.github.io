#include <stdio.h>

#define N 4
#define M 2

int a[N] = { 1, 2, 3, 4 };
int chosen[M];

void combine(int a[], int n, int m, int start, int depth)
{
    int i;

    if (depth == m) {
        for (i = 0; i < m; i++)
            printf("%d ", chosen[i]);
        printf("\n");
        return;
    }

    for (i = start; i < n; i++) {
        chosen[depth] = a[i];
        combine(a, n, m, i + 1, depth + 1);
    }
}

int main(void)
{
    combine(a, N, M, 0, 0);
    return 0;
}