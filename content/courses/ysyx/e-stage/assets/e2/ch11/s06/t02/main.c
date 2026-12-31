#include <math.h>

double mysqrt(double y)
{
    double left = 0.0;
    double right = (y >= 1.0) ? y : 1.0;
    double x;

    while (1) {
        x = (left + right) / 2.0;

        if (fabs(x * x - y) < 0.001) {
            return x;
        }

        if (x * x < y) {
            left = x;
        } else {
            right = x;
        }
    }
}
