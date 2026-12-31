int binarysearch_first(int number)
{
    int mid, start = 0, end = LEN - 1;
    int result = -1;

    while (start <= end) {
        mid = (start + end) / 2;

        if (a[mid] < number) {
            start = mid + 1;
        } else if (a[mid] > number) {
            end = mid - 1;
        } else {
            result = mid;
            end = mid - 1;
        }
    }

    return result;
}