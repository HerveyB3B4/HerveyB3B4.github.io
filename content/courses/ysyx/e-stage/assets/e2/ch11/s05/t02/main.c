int second_min(int a[], int n)
{
    int i, min1, min2;

    if (n < 2) {
        return -1;
    }

    if (a[0] < a[1]) {
        min1 = a[0];
        min2 = a[1];
    } else {
        min1 = a[1];
        min2 = a[0];
    }

    for (i = 2; i < n; i++) {
        if (a[i] < min1) {
            min2 = min1;
            min1 = a[i];
        } else if (a[i] < min2) {
            min2 = a[i];
        }
    }

    return min2;
}