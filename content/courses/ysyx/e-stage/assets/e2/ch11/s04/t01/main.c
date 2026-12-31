int partition(int start, int end)
{
    int pivot = a[start];
    int i = start, j = end;

    while (i < j) {
        while (i < j && a[j] >= pivot)
            --j;
        if (i < j)
            a[i++] = a[j];

        while (i < j && a[i] <= pivot)
            ++i;
        if (i < j)
            a[j--] = a[i];
    }

    a[i] = pivot;
    return i;
}