#import "@cianel/core:0.1.0": doc
#import "@preview/mitex:0.2.8": mi, mitex
#show: doc.with(
  title: "[USACO09OCT] Invasion of the Milkweed G",
  date: "2024-01-29",
  tags: ("搜索", "广度优先搜索", "洪水填充"),
)

= 题目描述

== DESCRIPTION

Farmer John has always done his best to keep the pastures full of luscious, delicious healthy grass for the cows. He has lost the battle, though, as the evil milkweed has attained a foothold in the northwest part of his farm.

The pasture, as usual, is partitioned into a rectilinear grid of height #mi(`Y`) (#mi(`1 \leq Y \leq 100`)) and width #mi(`X`) (#mi(`1 \leq X \leq 100`)) with #mi(`(1,1)`) being in the lower left corner (i.e., arranged as a normal #mi(`X`),#mi(`Y`) coordinate grid). The milkweed has initially begun growing at square #mi(`(M_x,M_y)`). Each week the milkweed propagates to all non-rocky squares that surround any square it already occupies, as many as eight more squares (both the rectilinear squares and the diagonals). After only one week in those squares, it is ready to move on to more squares.

Bessie wants to enjoy all the grass she can before the pastures are taken over by milkweed. She wonders how long it can last. If the milkweed is in square #mi(`(M_x,M_y)`) at time zero, at what time does it complete its invasion of the pasture (which, for the given input data, will always happen)?

The pasture is described by a picture with '.'s for grass and '\\\*'s for boulders, like this example with #mi(`X=4`) and #mi(`Y=3`):

```
....
..*.
.**.
```

If the milkweed started in the lower left corner (row=#mi(`1`), column=#mi(`1`)), then the map would progress like this:

```
    ....  ....  MMM.  MMMM  MMMM
    ..*.  MM*.  MM*.  MM*M  MM*M
    M**.  M**.  M**.  M**.  M**M
week  0    1    2    3    4
```

The milkweed has taken over the entire field after #mi(`4`) weeks.

== INPUT FORMAT

Line #mi(`1`): Four space-separated integers: #mi(`X`), #mi(`Y`), #mi(`M_x`), and #mi(`M_y`)

Lines #mi(`2 \dots Y+1`): Line #mi(`y+1`) describes row (#mi(`Y+2-y`)) of the field with #mi(`X`) characters ('.' for grass and '\\\*' for a boulder)

== OUTPUT FORMAT

Line #mi(`1`): A single integer that is the week number when the milkweed takes over the last remaining non-boulder square of the pasture.

== SAMPLE INPUT

```
4 3 1 1 
.... 
..*. 
.**.
```

== SAMPLE OUTPUT

```
4
```

= 题目大意

Farmer John一直努力让他的草地充满鲜美多汁的而又健康的牧草。可惜天不从人愿，他在植物大战人类中败下阵来。邪恶的乳草已经在他的农场的西北部份占领了一片立足之地。

草地像往常一样，被分割成一个高度为 #mi(`Y`) (#mi(`1 \leq Y \leq 100`)), 宽度为 #mi(`X`) (#mi(`1 \leq X \leq 100`))的直角网格。#mi(`(1,1)`) 是左下角的格(也就是说坐标排布跟一般的 #mi(`X`) , #mi(`Y`) 坐标相同)。乳草一开始占领了格 #mi(`(M_x,M_y)`) 。每个星期，乳草传播到已被乳草占领的格子四面八方的每一个没有很多石头的格(包括垂直与水平相邻的和对角在线相邻的格)。1周之后，这些新占领的格又可以把乳草传播到更多的格里面了。

Bessie想要在草地被乳草完全占领之前尽可能的享用所有的牧草。她很好奇到底乳草要多久才能占领整个草地。如果乳草在0时刻处于格 #mi(`(M_x,M_y)`) ，那么会在哪个时刻它们可以完全占领入侵整片草地呢？对给定的数据总是会发生。

= 题解

洪水填充(广度优先搜索)模板题，但是读入很阴间，读入的坐标系和传统意义上的坐标系颠倒 #strike[USACO是这样的]

= 代码实现

```cpp
#include <bits/stdc++.h>

using namespace std;

const int N = 100 + 5;
const int dx[] = {1, 1, 1, -1, -1, -1, 0, 0};
const int dy[] = {1, 0, -1, 1, 0, -1, 1, -1};

struct Node
{
    int x, y, s;
};

int n, m, mx, my;
char a[N][N];

bool vis[N][N];
int bfs(int x, int y)
{
    int ans = 0;
    queue<Node> Q;
    Q.push((Node){x, y, 0});
    vis[x][y] = true;
    while (!Q.empty())
    {
        Node u = Q.front(), v;
        Q.pop();
        ans = u.s;
        for (int i = 0; i < 8; i++)
        {
            v.x = u.x + dx[i], v.y = u.y + dy[i], v.s = u.s + 1;
            if (a[v.x][v.y] == '.' && !vis[v.x][v.y])
            {
                vis[v.x][v.y] = true;
                Q.push(v);
            }
        }
    }
    return ans;
}

int main()
{
    scanf("%d%d%d%d", &m, &n, &my, &mx);
    for (int i = n; i >= 1; i--)
        for (int j = 1; j <= m; j++)
            cin >> a[i][j];
    printf("%d", bfs(mx, my));
    return 0;
}
```
