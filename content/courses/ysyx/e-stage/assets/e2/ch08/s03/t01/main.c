#include <stdio.h>
#include <stdlib.h>
#include <time.h>

#define N 20

int a[N];

void gen_random(int upper_bound)
{
    int i;
    for (i = 0; i < N; i++)
        a[i] = rand() % upper_bound;
}

int main(void)
{
    int i, histogram[10] = {0}, row = 1, total = N;

    srand(time(NULL));

    gen_random(10);
    for (i = 0; i < N; i++)
        histogram[a[i]]++;

    for (i = 0; i < 10; i++)
        printf("%d  ", i);
    printf("\n");
    for (row = 1; total > 0; row++) {
        for (i = 0; i < 10; i++) {
            if (histogram[i] >= row) {
                printf("*  ");
                total--;
            } else
                printf("   ");
        }
        printf("\n");
    }

	return 0;
}