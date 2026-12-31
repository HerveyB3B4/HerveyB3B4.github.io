int order_statistic(int start, int end, int k)
{
    if (start == end)
        return a[start];

    int p = partition(start, end);

    /* pivot 在当前区间中是第 i 小的 */
    int i = p - start + 1;

    if (k == i)
        return a[p];
    else if (k < i)
        return order_statistic(start, p - 1, k);
    else
        return order_statistic(p + 1, end, k - i);
}