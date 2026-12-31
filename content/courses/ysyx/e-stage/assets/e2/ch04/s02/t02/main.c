#include <stdio.h>
#include <stdlib.h>

void print_digits(int x)
{
	printf("unit digit: %d\n", abs(x) % 10);
	printf("tens digit: %d\n", abs(x) / 10 % 10);
}
