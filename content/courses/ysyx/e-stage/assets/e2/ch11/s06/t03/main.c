/* 递归实现 */
double mypow(double x, int n)
{
    if (n == 0)
        return 1.0;

    double half = mypow(x, n / 2);

    if (n % 2 == 0)
        return half * half;
    else
        return half * half * x;
}
/* 迭代实现 */
double mypow(double x, int n)
{
    double result = 1.0;
    double base = x;

    while (n > 0) {
        if (n % 2 == 1)
            result *= base;
        base *= base;
        n >>= 1;
    }

    return result;
}