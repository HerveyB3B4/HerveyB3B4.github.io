#include <stdio.h>
#include <stdlib.h>

int gcd(int a, int b)
{
    if (b == 0)
        return abs(a);
    return a % b == 0 ? abs(b) : gcd(b, a % b);
}

struct rational {
    int num, den;
};

struct rational make_rational(int n, int d)
{
    struct rational r;
    if (d == 0) {
        printf("Error: denominator is zero.\n");
        exit(1);
    }
    if (d < 0) {
        n = -n;
        d = -d;
    }
    int g = gcd(n, d);
    if (g == 0)
        g = 1;
    r.num = n / g;
    r.den = d / g;
    return r;
}

int numerator(struct rational r)
{
    return r.num;
}

int denominator(struct rational r)
{
    return r.den;
}

struct rational add_rational(struct rational a, struct rational b)
{
    return make_rational(
        numerator(a) * denominator(b) + denominator(a) * numerator(b),
        denominator(a) * denominator(b)
    );
}

struct rational sub_rational(struct rational a, struct rational b)
{
    return make_rational(
        numerator(a) * denominator(b) - denominator(a) * numerator(b),
        denominator(a) * denominator(b)
    );
}

struct rational mul_rational(struct rational a, struct rational b)
{
    return make_rational(
        numerator(a) * numerator(b),
        denominator(a) * denominator(b)
    );
}

struct rational div_rational(struct rational a, struct rational b)
{
    if (numerator(b) == 0) {
        printf("Error: division by zero.\n");
        exit(1);
    }
    return make_rational(
        numerator(a) * denominator(b),
        denominator(a) * numerator(b)
    );
}

void print_rational(struct rational r)
{
    if (denominator(r) == 1)
        printf("%d\n", numerator(r));
    else
        printf("%d/%d\n", numerator(r), denominator(r));
}

int main(void)
{
    struct rational a = make_rational(1, 8);  /* a=1/8 */
    struct rational b = make_rational(-1, 8); /* b=-1/8 */
    print_rational(add_rational(a, b));
    print_rational(sub_rational(a, b));
    print_rational(mul_rational(a, b));
    print_rational(div_rational(a, b));

    return 0;
}