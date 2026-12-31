#include <stdio.h>

int factorial(int n)
{
	if (n == 0)
		return 1;
	else {
		int recurse = factorial(n-1);
		int result = n * recurse;
		return result;
	}
}

int main(void)
{
	printf("factorial(3)=%d\n", factorial(3));
	return 0;
}
