#include <stdio.h>
#include <math.h>

struct complex_struct {
    double x, y;
};

double real_part(struct complex_struct z)
{
    return z.x;
}

double img_part(struct complex_struct z)
{
    return z.y;
}

double magnitude(struct complex_struct z)
{
    return sqrt(z.x * z.x + z.y * z.y);
}

double angle(struct complex_struct z)
{
    return atan2(z.y, z.x);
}

struct complex_struct make_from_real_img(double x, double y)
{
    struct complex_struct z;
    z.x = x;
    z.y = y;
    return z;
}

struct complex_struct make_from_mag_ang(double r, double A)
{
    struct complex_struct z;
    z.x = r * cos(A);
    z.y = r * sin(A);
    return z;
}

struct complex_struct add_complex(struct complex_struct z1, struct complex_struct z2)
{
    return make_from_real_img(real_part(z1) + real_part(z2),
                              img_part(z1) + img_part(z2));
}

struct complex_struct sub_complex(struct complex_struct z1, struct complex_struct z2)
{
    return make_from_real_img(real_part(z1) - real_part(z2),
                              img_part(z1) - img_part(z2));
}

struct complex_struct mul_complex(struct complex_struct z1, struct complex_struct z2)
{
    return make_from_mag_ang(magnitude(z1) * magnitude(z2),
                             angle(z1) + angle(z2));
}

struct complex_struct div_complex(struct complex_struct z1, struct complex_struct z2)
{
    return make_from_mag_ang(magnitude(z1) / magnitude(z2),
                             angle(z1) - angle(z2));
}

void print_complex(struct complex_struct z)
{
    double real = real_part(z);
    double img = img_part(z);
    const double eps = 1e-9;
    int real_zero = fabs(real) < eps;
    int img_zero = fabs(img) < eps;

    if (real_zero && img_zero) {
        printf("z=0.0\n");
        return;
    }
    if (img_zero) {
        printf("z=%f\n", real);
        return;
    }
    if (real_zero) {
        printf("z=%fi\n", img);
        return;
    }
    if (img < 0)
        printf("z=%f%fi\n", real, img);
    else
        printf("z=%f+%fi\n", real, img);
}

int main(void)
{
    const double PI = 3.14159265358979323846;

    struct complex_struct a = make_from_real_img(1.0, 2.0);
    struct complex_struct b = make_from_real_img(-1.0, 2.0);
    struct complex_struct c = make_from_mag_ang(2.0, PI / 2);
    struct complex_struct d = make_from_real_img(0.0, -2.0);
    struct complex_struct e = make_from_real_img(1.0, 0.0);
    struct complex_struct f = make_from_real_img(0.0, 0.0);

    print_complex(a);
    print_complex(b);
    print_complex(c);
    print_complex(d);
    print_complex(e);
    print_complex(f);
    print_complex(add_complex(a, b));
    print_complex(sub_complex(a, b));
    print_complex(mul_complex(a, b));
    print_complex(div_complex(a, b));
    print_complex(mul_complex(a, d));

    return 0;
}