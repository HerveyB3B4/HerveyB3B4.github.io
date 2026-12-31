#import "@cianel/core:0.1.0": doc
#import "@local/ysyx:0.1.0": ysyx-setup, question, discussion
#show: doc.with(
  title: "E2 C 语言程序设计",
  date: "2026-11-12",
  order: 2,
  tags: ("YSYX/E阶段", "C语言", "系统编程",),
  summary: "《Linux C 编程一站式学习》思考题、编译器报错对照表与配套 C 源码记录。",
)
#show: ysyx-setup

= 通过线上网站学习C语言

#question[
  你之前应该已经使用过#link("https://godbolt.org/")[Compiler Explorer]这个在线网站来运行C程序了, 现在你将要系统地学习C语言程序设计, 并通过这个在线网站来完成一些编程作业.

  具体地, 你需要学习#link("http://akaedu.github.io/book/")[Linux C编程一站式学习]中的 第1~9章, 第11~16章, 第21章, 第23~25章, 以及第26章第1节(即"链表"). 你需要完成所有习题, 并在Compiler Explorer中测试你的程序是否正确.

  此外, 你需要在正确运行程序之后, 把相应的程序代码保存到本地, 一方面可以把这些程序作为你的作业保留下来, 另一方面, 后面在安装Linux后, 我们会要求你再次运行其中的一些代码.

  如果你对自己的C语言水平很有自信, 能够在不参考其他代码的情况下, 能独立编写一个链表程序并调试正确, 你可以跳过这部分学习. 如果你没有完整学习过C语言程序设计, 或者已经遗忘得差不多, 我们非常不建议你跳过这部分学习.
]

== 第 1 章 程序的基本概念

#question[
  1.1、解释执行的语言相比编译执行的语言有什么优缺点？

  这是我们的第一个思考题。本书的思考题通常要求读者系统地总结当前小节的知识，结合以前的知识，并经过一定的推理，然后作答。本书强调的是基本概念，读者应该抓住概念的定义和概念之间的关系来总结，比如本节介绍了很多概念：程序由语句或指令组成，计算机只能执行低级语言中的指令（汇编语言的指令要先转成机器码才能执行），高级语言要执行就必须先翻译成低级语言，翻译的方法有两种－－编译和解释，虽然有这样的不便，但高级语言有一个好处是平台无关性。什么是平台？一种平台，就是一种体系结构，就是一种指令集，就是一种机器语言，这些都可看作是一一对应的，上文并没有用“一一对应”这个词，但读者应该能推理出这个结论，而高级语言和它们不是一一对应的，因此高级语言是平台无关的，概念之间像这样的数量对应关系尤其重要。那么编译和解释的过程有哪些不同？主要的不同在于什么时候翻译和什么时候执行。

  现在回答这个思考题，根据编译和解释的不同原理，你能否在执行效率和平台无关性等方面做一下比较？
]

从执行效率方面比较，由于解释执行的语言在运行时解释，编译执行的语言在运行前就完成了翻译工作，且可以通过编译器进行优化，所以通常情况下编译执行的语言执行效率要高于解释执行的语言；

从平台无关性方面比较，解释执行的语言同一份脚本通常可以在兼容的多个平台上运行，编译执行的语言生成的可执行文件通常只适用于特定的平台。

#question[
  4.1、尽管编译器的错误提示不够友好，但仍然是学习过程中一个很有用的工具。你可以像上面那样，从一个正确的程序开始每次改动一小点，然后编译看是什么结果，如果出错了，就尽量记住编译器给出的错误提示并把改动还原。因为错误是你改出来的，你已经知道错误原因是什么了，所以能很容易地把错误原因和错误提示信息对应起来记住，这样下次你在毫无防备的情况下撞到这个错误提示时就会很容易想到错误原因是什么了。这样反复练习，有了一定的经验积累之后面对编译器的错误提示就会从容得多了。
]

#table(
  columns: (auto, 1fr),
  align: horizon,
  table.header([改动], [编译器提示]),
  [`stdio.h` -> `stdoi.h`],
  [
    ```plain
    main.c:1:10: fatal error: stdoi.h: No such file or directory
    1 | #include <stdoi.h>
      |          ^~~~~~~~~
    compilation terminated.
    ```
  ],

  [`printf("Hello, world.\n");` -> `printf(1);`],
  [
    ```plain
    main.c: In function ‘main’:
    main.c:7:12: error: passing argument 1 of ‘printf’ makes pointer from integer without a cast [-Wint-conversion]
        7 |     printf(1);
          |            ^
          |            |
          |            int
    In file included from main.c:1:
    /usr/include/stdio.h:370:43: note: expected ‘const char * restrict’ but argument is of type ‘int’
      370 | extern int printf (const char *__restrict __format, ...);
          |                    ~~~~~~~~~~~~~~~~~~~~~~~^~~~~~~~
    main.c:7:5: warning: format not a string literal and no format arguments [-Wformat-security]
        7 |     printf(1);
          |     ^~~~~~
    ```
  ],

  [`printf("Hello, world.\n");` -> `printf(0);`],
  [
    ```plain
    main.c: In function ‘main’:
    main.c:7:5: warning: argument 1 null where non-null expected [-Wnonnull]
        7 |     printf(0);
          |     ^~~~~~
    In file included from main.c:1:
    /usr/include/stdio.h:370:12: note: in a call to function ‘printf’ declared ‘nonnull’
      370 | extern int printf (const char *__restrict __format, ...);
          |            ^~~~~~
    main.c:7:5: warning: null format string [-Wformat-overflow=]
        7 |     printf(0);
          |     ^~~~~~~~~
    ```
  ],
)

== 第 2 章 常量、变量和表达式

#question[
  2.1、总结前面介绍的转义序列的规律，想想在printf的格式化字符串中怎么表示一个%字符？写个小程序试验一下。
]

#raw(read("assets/e2/ch02/s02/main.c"), lang: "c", block: true)

#question[
  5.1、假设变量x和n是两个正整数，我们知道x/n这个表达式的结果要取Floor，例如x是17，n是4，则结果是4。如果希望结果取Ceiling应该怎么写表达式呢？例如x是17，n是4，则结果是5；x是16，n是4，则结果是4。
]

#raw(read("assets/e2/ch02/s05/main.c"), lang: "c", block: true)

== 第 3 章 简单函数

#question[
  3.1、定义一个函数increment，它的作用是把传进来的参数加1。例如：

  ```c
  void increment(int x)
  {
    x = x + 1;
  }

  int main(void)
  {
    int i = 1, j = 2;
    increment(i); /* i now becomes 2 */
    increment(j); /* j now becomes 3 */
    return 0;
  }
  ```

  我们在main函数中调用increment增加变量i和j的值，这样能奏效吗？为什么？
]

不能奏效。因为这里的 i 和 j 按值传递，形参是实参的副本，函数里的修改不会影响函数外的值。

#question[
  3.2、如果在一个程序中调用了printf函数却不包含头文件，例如int main(void) { printf("\n"); }，编译时会报警告：warning: incompatible implicit declaration of built-in function ‘printf’。请分析错误原因。
]

这一编译警告说明 printf 函数没有被声明，出现这一警告原因是 printf 的声明在 stdio.h 库中，需要包含头文件 stdio.h 才能找到 printf 的函数声明。

== 第 4 章 分支语句

#question[
  1.1、以下程序段编译能通过，执行也不出错，但是执行结果不正确（根据第 3 节 “程序的调试”的定义，这是一个语义错误），请分析一下哪里错了。还有，既然错了为什么编译能通过呢？

  ```c
  int x = -1;
  if (x > 0);
    printf("x is positive.\n");
  ```
]

第 2 行 if 语句后多了一个 ; 导致分支语句内的语句块只有一条空语句，因此不论 x 为正数还是负数，都会输出 `x is positive.` ，导致执行结果不正确。但是由于空语句也属于语句，程序能够编译通过并且执行。

#question[
  2.1、写两个表达式，分别取整型变量x的个位和十位。
]

```c
abs(x) % 10
abs(x) / 10 % 10
```

#question[
  2.2、写一个函数，参数是整型变量x，功能是打印x的个位和十位。
]

#raw(read("assets/e2/ch04/s02/t02/main.c"), lang: "c", block: true)

#question[
  3.1、把代码段

  ```c
  if (x > 0 && x < 10);
  else
  	printf("x is out of range.\n");
  ```

  改写成下面这种形式：

  ```c
  if (____ || ____)
  	printf("x is out of range.\n");
  ```

  `____`应该怎么填？
]

```c
x <= 0 || x >= 10
```

#question[
  3.2、把代码段：

  ```c
  if (x > 0)
  	printf("Test OK!\n");
  else if (x <= 0 && y > 0)
  	printf("Test OK!\n");
  else
  	printf("Test failed!\n");
  ```

  改写成下面这种形式：

  ```c
  if (____ && ____)
  	printf("Test failed!\n");
  else
  	printf("Test OK!\n");
  ```

  `____`应该怎么填？
]

```c
x <= 0 && y <= 0
```

#question[
  3.3、有这样一段代码：

  ```c
  if (x > 1 && y != 1) {
  	...
  } else if (x < 1 && y != 1) {
  	...
  } else {
  	...
  }
  ```

  要进入最后一个else，x和y需要满足条件 `____ || ____`。这里应该怎么填？
]

```c
x == 1 || y == 1
```

#question[
  3.4、以下哪一个if判断条件是多余的可以去掉？这里所谓的“多余”是指，某种情况下如果本来应该打印Test OK!，去掉这个多余条件后仍然打印Test OK!，如果本来应该打印Test failed!，去掉这个多余条件后仍然打印Test failed!。

  ```c
  if (x<3 && y>3)
  	printf("Test OK!\n");
  else if (x>=3 && y>=3)
  	printf("Test OK!\n");
  else if (z>3 && x>=3)
  	printf("Test OK!\n");
  else if (z<=3 && y>=3)
  	printf("Test OK!\n");
  else
  	printf("Test failed!\n");
  ```
]

第 1 行的 `x < 3` 是多余的，可以去掉。

== 第 5 章 深入理解函数

#question[
  1.1、编写一个布尔函数int is_leap_year(int year)，判断参数year是不是闰年。如果某年份能被4整除，但不能被100整除，那么这一年就是闰年，此外，能被400整除的年份也是闰年。
]

#raw(read("assets/e2/ch05/s01/t01/main.c"), lang: "c", block: true)

#question[
  1.2、编写一个函数double myround(double x)，输入一个小数，将它四舍五入。例如myround(-3.51)的值是-4.0，myround(4.49)的值是4.0。可以调用math.h中的库函数ceil和floor实现这个函数。
]

#raw(read("assets/e2/ch05/s01/t02/main.c"), lang: "c", block: true)

#question[
  3.1、编写递归函数求两个正整数a和b的最大公约数（GCD，Greatest Common Divisor），使用Euclid算法：

  + 如果a除以b能整除，则最大公约数是b。

  + 否则，最大公约数等于b和a%b的最大公约数。

  Euclid算法是很容易证明的，请读者自己证明一下为什么这么算就能算出最大公约数。最后，修改你的程序使之适用于所有整数，而不仅仅是正整数。
]

#raw(read("assets/e2/ch05/s03/t01/gcd.c"), lang: "c", block: true)

Euclid算法证明如下：

设 $a = q b + r$ , 则 $r = a mod b$ .

则 $a$ 和 $b$ 的任意公约数也一定能够整除 $r$ , 反过来, $b$ 和 $r$ 的任意公约数也一定整除 $a$ , 所以

$
  gcd(a, b) = gcd(b, a mod b)
$

当 $r = 0$ 时， $b | a$ , 最大公约数为 $|b|$ .

#raw(read("assets/e2/ch05/s03/t01/gcd_prove.c"), lang: "c", block: true)

#question[
  3.2、编写递归函数求Fibonacci数列的第n项，这个数列是这样定义的：

  ```plain
  fib(0)=1
  fib(1)=1
  fib(n)=fib(n-1)+fib(n-2)
  ```
]

#raw(read("assets/e2/ch05/s03/t02/fib.c"), lang: "c", block: true)

== 第 6 章 循环语句

#question[
  1.1、用循环解决第 3 节 “递归”的所有习题，体会递归和循环这两种不同的思路。
]

#raw(read("assets/e2/ch06/s01/t01/main.c"), lang: "c", block: true)

#question[
  1.2、编写程序数一下1到100的所有整数中出现多少次数字9。在写程序之前先把这些问题考虑清楚：

  + 这个问题中的循环变量是什么？

  + 这个问题中的累加器是什么？用加法还是用乘法累积？

  + 在第 2 节 “if/else语句”的习题1写过取一个整数的个位和十位的表达式，这两个表达式怎样用到程序中？
]

+ 循环变量是1到100的所有整数, 记为 `i` .

+ 累加器是数字9出现的次数, 记为 `count` , 用加法累积.

+ 用于分别判断个位和十位是不是 $9$.

程序实现如下

#raw(read("assets/e2/ch06/s01/t02/main.c"), lang: "c", block: true)

#question[
  4.1、求素数这个程序只是为了说明break和continue的用法才这么写的，其实完全可以不用break和continue，请读者修改一下控制流程，去掉break和continue而保持功能不变。
]

#raw(read("assets/e2/ch06/s04/t01/main.c"), lang: "c", block: true)

#question[
  4.2、上一节讲过怎样把for循环改写成等价的while循环，但也提到如果循环体中有continue语句这两种形式就不等价了，想一想为什么不等价了？
]

把 `for (初始化; 条件; 更新)` 改写成 `初始化; while (条件) { ... 更新; }` 时，`continue` 会跳回 `while` 的条件判断，跳过循环体末尾的“更新”语句；而 `for` 中的 `continue` 会先执行“更新”再判断条件，所以两者不等价。

#question[
  5.1、上面打印的小九九有一半数据是重复的，因为8*9和9*8的结果一样。请修改程序打印这样的小九九：
  ```plain
  1	
  2	4	
  3	6	9	
  4	8 12	16	
  5	10	15	20	25	
  6	12	18	24	30	36	
  7	14	21	28	35	42	49	
  8	16	24	32	40	48	56	64	
  9	18	27	36	45	54	63	72	81
  ```
]

#raw(read("assets/e2/ch06/s05/t01/main.c"), lang: "c", block: true)

#question[
  5.2、编写函数`diamond`打印一个菱形。如果调用`diamond(3, '*')`则打印：
  ```plain
  	*
  *	*	*
  	*
  ```
  如果调用`diamond(5, '+')`则打印：
  ```plain
  		+
  	+	+	+
  +	+	+	+	+
  	+	+	+
  		+
  ```
  如果用偶数做参数则打印错误提示。
]

#raw(read("assets/e2/ch06/s05/t02/main.c"), lang: "c", block: true)

== 第 7 章 结构体

#question[
  2.1、在本节的基础上实现一个打印复数的函数，打印的格式是x+yi，如果实部或虚部为0则省略，例如：1.0、-2.0i、-1.0+2.0i、1.0-2.0i。最后编写一个main函数测试本节的所有代码。想一想这个打印函数应该属于上图中的哪一层？
]

#raw(read("assets/e2/ch07/s02/t01/main.c"), lang: "c", block: true)

#question[
  2.2、实现一个用分子分母的格式来表示有理数的结构体rational以及相关的函数，rational结构体之间可以做加减乘除运算，运算的结果仍然是rational。测试代码如下：

  ```c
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
  ```

  注意要约分为最简分数，例如1/8和-1/8相减的打印结果应该是1/4而不是2/8，可以利用第 3 节 “递归”练习题中的Euclid算法来约分。在动手编程之前先思考一下这个问题实现了什么样的数据抽象，抽象层应该由哪些函数组成。
]

#raw(read("assets/e2/ch07/s02/t02/main.c"), lang: "c", block: true)

#question[
  3.1、本节只给出了make_from_real_img和make_from_mag_ang函数的实现，请读者自己实现real_part、img_part、magnitude、angle这些函数。
]

#raw(read("assets/e2/ch07/s03/t01/main.c"), lang: "c", block: true)

#question[
  3.2、编译运行下面这段程序：

  #raw(read("assets/e2/ch07/s03/t02/main.c"), lang: "c", block: true)

  结果是什么？并解释一下为什么是这样的结果。
]

编译时会出现如下警告

```plain
main.c: In function ‘main’:
main.c:8:9: warning: ‘RECTANGULAR’ is used uninitialized [-Wuninitialized]
    8 |         printf("%d %d\n", RECTANGULAR, POLAR);
      |         ^~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
main.c:7:13: note: ‘RECTANGULAR’ was declared here
    7 |         int RECTANGULAR;
      |             ^~~~~~~~~~~
```

说明此时 `RECTANGULAR` 读取的是 main 函数中定义的局部变量，此时局部变量未初始化，其值不确定，因此，运行程序得到的结果为

```plain
0 2
```

== 第 8 章 数组

#question[
  1.1、编写一个程序，定义两个类型和长度都相同的数组，将其中一个数组的所有元素拷贝给另一个。既然数组不能直接赋值，想想应该怎么实现。
]

使用循环实现即可.

#raw(read("assets/e2/ch08/s01/t01/main.c"), lang: "c", block: true)

#question[
  2.1、用rand函数生成[10, 20]之间的随机整数，表达式应该怎么写？
]

```c
10 + rand() % 11
```

#question[
  3.1、补完本节直方图程序的main函数，以可视化的形式打印直方图。例如上一节统计20个随机数的结果是：

  ```plain
  0  1  2  3  4  5  6  7  8  9

  *  *  *  *     *  *  *     *
  *     *  *     *  *  *     *
        *  *        *
                    *
                    *
  ```
]

#raw(read("assets/e2/ch08/s03/t01/main.c"), lang: "c", block: true)

#question[
  3.2、定义一个数组，编程打印它的全排列。比如定义：

  ```c
  #define N 3
  int a[N] = { 1, 2, 3 };
  ```

  则运行结果是：

  ```shell
  $ ./a.out
  1 2 3 
  1 3 2 
  2 1 3 
  2 3 1 
  3 2 1 
  3 1 2 
  1 2 3
  ```

  程序的主要思路是：

  + 把第1个数换到最前面来（本来就在最前面），准备打印1xx，再对后两个数2和3做全排列。

  + 把第2个数换到最前面来，准备打印2xx，再对后两个数1和3做全排列。

  + 把第3个数换到最前面来，准备打印3xx，再对后两个数1和2做全排列。

  可见这是一个递归的过程，把对整个序列做全排列的问题归结为对它的子序列做全排列的问题，注意我没有描述Base Case怎么处理，你需要自己想。你的程序要具有通用性，如果改变了N和数组a的定义（比如改成4个数的数组），其它代码不需要修改就可以做4个数的全排列（共24种排列）。

  完成了上述要求之后再考虑第二个问题：如果再定义一个常量M表示从N个数中取几个数做排列（N == M时表示全排列），原来的程序应该怎么改？

  最后再考虑第三个问题：如果要求从N个数中取M个数做组合而不是做排列，就不能用原来的递归过程了，想想组合的递归过程应该怎么描述，编程实现它。
]

+ 全排列

  #raw(read("assets/e2/ch08/s03/t02/q1.c"), lang: "c", block: true)

+ 排列

  #raw(read("assets/e2/ch08/s03/t02/q2.c"), lang: "c", block: true)

+ 组合

  #raw(read("assets/e2/ch08/s03/t02/q3.c"), lang: "c", block: true)

#discussion[
  4.留给读者思考的问题是：(man - computer + 4) % 3 - 1这个神奇的表达式是如何比较出0、1、2这三个数字在“剪刀石头布”意义上的大小的？
]

这个表达式的巧妙之处在于它把"剪刀石头布"的胜负关系映射成了一个模 3 的运算。

程序中 `0`、`1`、`2` 分别代表剪刀、石头、布，它们之间的关系为：`0` 胜 `2`，`1` 胜 `0`，`2` 胜 `1`。

设 `man - computer` 为 `d`，它的取值只可能是 `-2` 到 `2`，表达式通过加 `4` 把 `d` 的取值区间调整到 `2 ~ 6` 之间，再 `% 3`，再减去 `1`，将取值范围变成 `-1`、`0`、`1`，对应"输、平、赢"三种结局，程序只需判断它是正是负就能输出结果。

#table(
  columns: (1fr, 1fr, 1fr, auto),
  align: center,
  table.header([`man`], [`computer`], [`result`], [*结果*]),
  [0 剪刀], [0 剪刀], [0], [平],
  [0 剪刀], [1 石头], [-1], [输],
  [0 剪刀], [2 布], [1], [赢],
  [1 石头], [0 剪刀], [1], [赢],
  [1 石头], [1 石头], [0], [平],
  [1 石头], [2 布], [-1], [输],
  [2 布], [0 剪刀], [-1], [输],
  [2 布], [1 石头], [1], [赢],
  [2 布], [2 布], [0], [平],
)

== 第 10 章 gdb

#question[
  1.1、用gdb一步一步跟踪第 3 节 “递归”讲的factorial函数，对照着图 5.2 “factorial(3)的调用过程”查看各层栈帧的变化情况，练习本节所学的各种gdb命令。
]

```shell
$ gcc -g main.c -o main
$ gdb main
GNU gdb (Ubuntu 17.1-2ubuntu1) 17.1
Copyright (C) 2025 Free Software Foundation, Inc.
License GPLv3+: GNU GPL version 3 or later <http://gnu.org/licenses/gpl.html>
This is free software: you are free to change and redistribute it.
There is NO WARRANTY, to the extent permitted by law.
Type "show copying" and "show warranty" for details.
This GDB was configured as "x86_64-linux-gnu".
Type "show configuration" for configuration details.
For bug reporting instructions, please see:
<https://www.gnu.org/software/gdb/bugs/>.
Find the GDB manual and other documentation resources online at:
    <http://www.gnu.org/software/gdb/documentation/>.

For help, type "help".
Type "apropos word" to search for commands related to "word"...
Reading symbols from main...
(gdb) l 1
1       #include <stdio.h>
2
3       int factorial(int n)
4       {
5               if (n == 0)
6                       return 1;
7               else {
8                       int recurse = factorial(n-1);
9                       int result = n * recurse;
10                      return result;
# l 1：从第 1 行开始列出源代码，每次列 10 行。

(gdb) l
11              }
12      }
13
14      int main(void)
15      {
16              printf("factorial(3)=%d\n", factorial(3));
17              return 0;
18      }
# 直接输入 l：继续列出后面的 10 行。
# 本题源码关键点：
#   第 5 行：递归出口 if (n == 0)
#   第 8 行：递归调用 factorial(n-1)
#   第 9 行：计算 n * recurse
#   第 16 行：main 中调用 factorial(3)
(gdb) start
Temporary breakpoint 1 at 0x118c: file main.c, line 16.
Starting program: /mnt/e/Projects/OneStudentOneChip/docs/E2/src/ch10/s01/t01/main
[Thread debugging using libthread_db enabled]
Using host libthread_db library "/usr/lib/x86_64-linux-gnu/libthread_db.so.1".

Temporary breakpoint 1, main () at main.c:16
16              printf("factorial(3)=%d\n", factorial(3));
# start：开始执行程序，停在 main 函数的第一条可执行语句前。
# 这里停在 main.c:16，即 printf 调用之前。
# 注意：此时 factorial(3) 还没有被调用。
(gdb) s
factorial (n=3) at main.c:5
5               if (n == 0)
# s（step）：单步执行，遇到函数调用则进入函数。
# 这里从 main 进入 factorial(3)，停在 if (n == 0) 这一行。

(gdb) bt
#0  factorial (n=3) at main.c:5
#1  0x0000555555555196 in main () at main.c:16
# bt（backtrace）：查看函数调用栈。
# #0 是当前正在执行的函数帧：factorial(n=3)。
# #1 是调用者：main，位于 main.c:16。

(gdb) p n
$1 = 3
# p（print）：打印表达式 n 的值。
# 当前帧是 factorial(3)，所以 n=3。
# $1 是 gdb 自动保存的历史结果编号。
(gdb) s
8                       int recurse = factorial(n-1);
# 执行到第 8 行：准备递归调用 factorial(n-1)。

(gdb) s
factorial (n=2) at main.c:5
5               if (n == 0)
# 再次 s，进入下一层 factorial(2)。

(gdb) bt
#0  factorial (n=2) at main.c:5
#1  0x0000555555555172 in factorial (n=3) at main.c:8
#2  0x0000555555555196 in main () at main.c:16
# 栈帧增加一层：
#   #0 当前是 factorial(2)
#   #1 调用者是 factorial(3)，停在 main.c:8 的递归调用处
#   #2 是 main

(gdb) p n
$2 = 2
# 当前帧 factorial(2) 的参数 n=2。

(gdb) s
8                       int recurse = factorial(n-1);
(gdb)
factorial (n=1) at main.c:5
5               if (n == 0)
# 直接回车表示重复上一条命令 s。
# 进入 factorial(1)。

(gdb) bt
#0  factorial (n=1) at main.c:5
#1  0x0000555555555172 in factorial (n=2) at main.c:8
#2  0x0000555555555172 in factorial (n=3) at main.c:8
#3  0x0000555555555196 in main () at main.c:16
# 栈帧继续增加：factorial(1)、factorial(2)、factorial(3)、main。

(gdb) p n
$3 = 1
# 当前帧 factorial(1) 的 n=1。

(gdb) s
8                       int recurse = factorial(n-1);
(gdb)
factorial (n=0) at main.c:5
5               if (n == 0)
# 进入最后一层 factorial(0)。

(gdb) bt
#0  factorial (n=0) at main.c:5
#1  0x0000555555555172 in factorial (n=1) at main.c:8
#2  0x0000555555555172 in factorial (n=2) at main.c:8
#3  0x0000555555555172 in factorial (n=3) at main.c:8
#4  0x0000555555555196 in main () at main.c:16
# 此时共有 5 个栈帧：
#   #0 factorial(0)
#   #1 factorial(1)
#   #2 factorial(2)
#   #3 factorial(3)
#   #4 main
# 说明：每递归一层，就新增一个栈帧；当前正在执行的函数总是 #0。

(gdb) p n
$4 = 0
# factorial(0) 的 n=0，满足递归出口 if (n == 0)。
(gdb) f 1
#1  0x0000555555555172 in factorial (n=1) at main.c:8
8                       int recurse = factorial(n-1);
# f 1（frame 1）：切换到编号为 1 的栈帧，即 factorial(1)。
# 此时它停在 main.c:8 的递归调用处，正在等待 factorial(0) 返回。

(gdb) i locals
recurse = 12582912
result = 0
# i locals（info locals）：查看当前帧的局部变量。
# 注意：此时 factorial(1) 还没有完成第 8 行的赋值，
# 所以 recurse 和 result 仍是未初始化的栈上残留值。
# 12582912 不是递归计算结果，而是未初始化值。

(gdb) f 2
#2  0x0000555555555172 in factorial (n=2) at main.c:8
8                       int recurse = factorial(n-1);
(gdb) i locals
recurse = -12280
result = 32767
# 切换到 factorial(2) 帧。
# 同样，它正在等待 factorial(1) 返回，recurse、result 尚未正确赋值。

(gdb) f 3
#3  0x0000555555555172 in factorial (n=3) at main.c:8
8                       int recurse = factorial(n-1);
(gdb) i locals
recurse = 0
result = 0
# 切换到 factorial(3) 帧。
# 它也在等待 factorial(2) 返回，局部变量尚未完成赋值。

(gdb) f 0
#0  factorial (n=0) at main.c:5
5               if (n == 0)
# f 0：切回当前正在执行的 factorial(0) 帧。
# 结论：每层递归都有独立的栈帧和独立的 n、recurse、result。
(gdb) s
6                       return 1;
# 执行 factorial(0) 的 return 1; 递归出口开始返回。

(gdb)
12      }
# 直接回车重复 s，执行到 factorial(0) 的函数体结束处。

(gdb) bt
#0  factorial (n=0) at main.c:12
#1  0x0000555555555172 in factorial (n=1) at main.c:8
#2  0x0000555555555172 in factorial (n=2) at main.c:8
#3  0x0000555555555172 in factorial (n=3) at main.c:8
#4  0x0000555555555196 in main () at main.c:16
# 此时 factorial(0) 还停在函数结尾，尚未完全返回到 factorial(1)。

(gdb) s
9                       int result = n * recurse;
# 再执行 s，factorial(0) 返回 1，控制回到 factorial(1) 的第 9 行。
# 此时 factorial(1) 的 recurse 已经收到 factorial(0) 的返回值 1。

(gdb)
10                      return result;
# 执行到 factorial(1) 的 return result。

(gdb) i locals
recurse = 1
result = 1
# factorial(1) 中：
#   recurse = 1（来自 factorial(0)）
#   result = n * recurse = 1 * 1 = 1
# 所以 factorial(1) 将返回 1。

(gdb) s
12      }
# factorial(1) 执行到函数结尾。

(gdb)
9                       int result = n * recurse;
# 再 s，factorial(1) 返回 1，控制回到 factorial(2) 的第 9 行。

(gdb) i locals
recurse = 1
result = 32767
# factorial(2) 中 recurse=1，来自 factorial(1) 的返回值。
# result 还没执行第 9 行赋值，所以 32767 是未初始化值，无意义。

(gdb) s
10                      return result;
(gdb) i locals
recurse = 1
result = 2
# factorial(2) 计算 result = n * recurse = 2 * 1 = 2。
# 所以 factorial(2) 将返回 2。

(gdb) s
12      }
(gdb)
9                       int result = n * recurse;
# factorial(2) 返回 2，控制回到 factorial(3) 的第 9 行。

(gdb)
10                      return result;
(gdb) i locals
recurse = 2
result = 6
# factorial(3) 中 recurse=2，来自 factorial(2) 的返回值。
# result = n * recurse = 3 * 2 = 6。
# 所以 factorial(3) 返回 6。

(gdb) s
12      }
# factorial(3) 执行到函数结尾，即将返回 main。
(gdb) finish
Run till exit from #0  __printf (format=0x555555556004 "factorial(3)=%d\n") at ./stdio-common/printf.c:28
factorial(3)=6
main () at main.c:17
17              return 0;
Value returned is $5 = 15
# finish：运行到当前函数返回。
# 注意：这条记录中 finish 实际停在 __printf 的返回处，
# 因此 Value returned is $5 = 15 是 printf 的返回值。
# printf 返回“实际打印的字符数”：
#   "factorial(3)=6\n" 共 15 个字符，所以返回 15。
# factorial(3) 的返回值 6 已经在上面的 i locals 中看到，
# 并且 printf 已经打印出 factorial(3)=6。

(gdb) n
18      }
# n（next）：单步执行，但不进入函数。
# 这里执行 main 的 return 0; 后停到 main 的结束大括号。

(gdb)
__libc_start_call_main (main=main@entry=0x555555555184 <main>, argc=argc@entry=1, argv=argv@entry=0x7fffffffd158)
    at ../sysdeps/nptl/libc_start_call_main.h:83
⚠️ warning: 83  ../sysdeps/nptl/libc_start_call_main.h: No such file or directory
# 直接回车重复 n。

(gdb)
[Inferior 1 (process 2776) exited normally]
# 程序正常退出。

(gdb) q
# q（quit）：退出 gdb 调试环境。
```

#question[
  2.1、看下面的程序：

  ```c
  #include <stdio.h>

  int main(void)
  {
    int i;
    char str[6] = "hello";
    char reverse_str[6] = "";

    printf("%s\n", str);
    for (i = 0; i < 5; i++)
      reverse_str[5-i] = str[i];
    printf("%s\n", reverse_str);
    return 0;
  }
  ```
  首先用字符串"hello"初始化一个字符数组str（算上'\0'共6个字符）。然后用空字符串""初始化一个同样长的字符数组reverse_str，相当于所有元素用'\0'初始化。然后打印str，把str倒序存入reverse_str，再打印reverse_str。然而结果并不正确：

  ```shell
  $ ./main 
  hello
  ```

  我们本来希望reverse_str打印出来是olleh，结果什么都没有。重点怀疑对象肯定是循环，那么简单验算一下，i=0时，reverse_str[5]=str[0]，也就是'h'，i=1时，reverse_str[4]=str[1]，也就是'e'，依此类推，i=0,1,2,3,4，共5次循环，正好把h,e,l,l,o五个字母给倒过来了，哪里不对了？用gdb跟踪循环，找出错误原因并改正。
]

```shell
$ gcc -g main.c -o main
$ gdb main
GNU gdb (Ubuntu 17.1-2ubuntu1) 17.1
Copyright (C) 2025 Free Software Foundation, Inc.
License GPLv3+: GNU GPL version 3 or later <http://gnu.org/licenses/gpl.html>
This is free software: you are free to change and redistribute it.
There is NO WARRANTY, to the extent permitted by law.
Type "show copying" and "show warranty" for details.
This GDB was configured as "x86_64-linux-gnu".
Type "show configuration" for configuration details.
For bug reporting instructions, please see:
<https://www.gnu.org/software/gdb/bugs/>.
Find the GDB manual and other documentation resources online at:
    <http://www.gnu.org/software/gdb/documentation/>.

For help, type "help".
Type "apropos word" to search for commands related to "word"...
Reading symbols from main...
(gdb) l
1       #include <stdio.h>
2
3       int main(void)
4       {
5               int i;
6               char str[6] = "hello";
7               char reverse_str[6] = "";
8
9               printf("%s\n", str);
10              for (i = 0; i < 5; i++)
(gdb) l
11                      reverse_str[5-i] = str[i];
12              printf("%s\n", reverse_str);
13              return 0;
14      }
# 查看代码

(gdb) b 11
Breakpoint 1 at 0x11b3: file main.c, line 11.
# b 11（break 11）：在第 11 行设置断点。
# 断点设在循环体，每次执行倒序赋值前都会停下来。

(gdb) b 12
Breakpoint 2 at 0x11d8: file main.c, line 12.
# 在第 12 行再设一个断点，用于循环结束后观察整个数组。

(gdb) r
Starting program: /mnt/e/Projects/OneStudentOneChip/docs/E2/src/ch10/s02/t01/main

This GDB supports auto-downloading debuginfo from the following URLs:
  <https://debuginfod.ubuntu.com>
Enable debuginfod for this session? (y or [n]) y
Debuginfod has been enabled.
To make this setting permanent, add 'set debuginfod enabled on' to .gdbinit.
[Thread debugging using libthread_db enabled]
Using host libthread_db library "/usr/lib/x86_64-linux-gnu/libthread_db.so.1".
hello

Breakpoint 1, main () at main.c:11
11                      reverse_str[5-i] = str[i];
# r（run）：从程序开头连续运行，到达第一个断点后停下。
# 先执行了第 9 行 printf("%s\n", str)，所以终端先打印了 hello。
# 现在停在第一次循环体之前，即 i=0 时。

(gdb) display reverse_str
1: reverse_str = "\000\000\000\000\000"
# display reverse_str：跟踪显示整个数组，每次停下来都显示它的值。
# 此时 reverse_str 由 "" 初始化，所有元素都是 '\0'。
# gdb 按字符串显示，第一个 '\0' 就结束，所以显示为全 \000。

(gdb) c
Continuing.

Breakpoint 1, main () at main.c:11
11                      reverse_str[5-i] = str[i];
1: reverse_str = "\000\000\000\000\000h"
# c（continue）：连续运行到下一个断点。
# 第一次循环执行了 reverse_str[5-0] = str[0]，
# 即 reverse_str[5] = 'h'。
# 注意：reverse_str[0] 仍然是 '\0'。

(gdb) c
Continuing.

Breakpoint 1, main () at main.c:11
11                      reverse_str[5-i] = str[i];
1: reverse_str = "\000\000\000\000eh"
# 第二次循环：i=1，执行 reverse_str[4] = 'e'。
# 数组从末尾往前填：reverse_str[5]='h'，reverse_str[4]='e'。
# reverse_str[0] 依旧为 '\0'。

(gdb) c
Continuing.

Breakpoint 1, main () at main.c:11
11                      reverse_str[5-i] = str[i];
1: reverse_str = "\000\000\000leh"
# 第三次循环：i=2，执行 reverse_str[3] = 'l'。

(gdb) c
Continuing.

Breakpoint 1, main () at main.c:11
11                      reverse_str[5-i] = str[i];
1: reverse_str = "\000\000lleh"
# 第四次循环：i=3，执行 reverse_str[2] = 'l'。

(gdb) c
Continuing.

Breakpoint 1, main () at main.c:11
11                      reverse_str[5-i] = str[i];
1: reverse_str = "\000olleh"
# 第五次循环：i=4，执行 reverse_str[1] = 'o'。
# 到这里 5 次循环结束，字母已经倒序写入 reverse_str[1..5]：
#   reverse_str[1]='o', [2]='l', [3]='l', [4]='e', [5]='h'
# 但是 reverse_str[0] 仍然是 '\0'。

(gdb) c
Continuing.

Breakpoint 2, main () at main.c:12
12              printf("%s\n", reverse_str);
1: reverse_str = "\000olleh"
# 循环结束，到达第 12 行断点。
# display 显示 reverse_str = "\000olleh"：
#   [0] = '\0'，[1]='o'，[2]='l'，[3]='l'，[4]='e'，[5]='h'。
# 问题就在这里：printf("%s", reverse_str) 从 reverse_str[0] 开始打印，
# 遇到第一个字符 '\0' 就停止，所以什么也不打印，只输出一个换行。

(gdb) n
13              return 0;
1: reverse_str = "\000olleh"
# n（next）：单步执行，不进入函数。
# 执行了 printf("%s\n", reverse_str)，终端只输出一个空行。
# 再次确认：reverse_str[0] 是 '\0'，导致字符串打印为空。

(gdb)
14      }
1: reverse_str = "\000olleh"
# 直接回车重复 n，执行到 main 的结束大括号。

(gdb) c
Continuing.
[Inferior 1 (process 1434) exited normally]
# 程序正常退出。

(gdb) q
# q（quit）：退出 gdb 调试环境。
```

可以发现 `reverse[0]` 还是 '\0' ，循环体中的 `reverse_str[5-i] = str[i];` 有问题，应该修改为 `reverse_str[4-i] = str[i];`.

#question[
  3.现在请思考一下为什么加上检查非法字符的代码之后输入超长也会报错。
]

因为当 `i` 增长到 `5` 时，`input[5]`（即 `i` 的第一个字节）值为 5，ASCII `0x05`，不在 `'0'`(0x30) 到 `'9'`(0x39) 之间，因此非法字符检查触发。

== 第 11 章 排序与查找

#discussion[
  是不是任何情况下归并排序都优于插入排序呢？哪些情况适用插入排序而不适用归并排序？
]

不一定，在数据量较小、数组基本有序、额外空间少或者需要在线处理的情况下时插入排序可能优于归并排序。

#question[
  4.1、快速排序是另外一种采用分而治之策略的排序算法，在平均情况下的时间复杂度也是Θ(nlgn)，但比归并排序有更小的时间常数。它的基本思想是这样的：

  ```c
    int partition(int start, int end)
    {
      从a[start..end]中选取一个pivot元素（比如选a[start]为pivot）;
      在一个循环中移动a[start..end]的数据，将a[start..end]分成两半，
      使a[start..mid-1]比pivot元素小，a[mid+1..end]比pivot元素大，而a[mid]就是pivot元素;
      return mid;
    }

    void quicksort(int start, int end)
    {
      int mid;
      if (end > start) {
        mid = partition(start, end);
        quicksort(start, mid-1);
        quicksort(mid+1, end);
      }
    }
  ```
  请补完partition函数，这个函数有多种写法，请选择时间常数尽可能小的实现方法。想想快速排序在最好和最坏情况下的时间复杂度是多少？快速排序在平均情况下的时间复杂度分析起来比较复杂，有兴趣的读者可以参考[算法导论]。
]

`partition` 函数的实现如下

#raw(read("assets/e2/ch11/s04/t01/main.c"), lang: "c", block: true)

快速排序在最好的情况下时间复杂度是 $O(n lg n)$ , 最坏的情况下时间复杂度是 $O(n^2)$

#question[
  5.1、实现一个算法，在一组随机排列的数中找出最小的一个。你能想到的最直观的算法一定是Θ(n)的，想想有没有比Θ(n)更快的算法？
]

#raw(read("assets/e2/ch11/s05/t01/main.c"), lang: "c", block: true)

没有比Θ(n)更快的算法，因为每个元素都至少需要与最小值比较一次才能排除其不是最小值的可能。

#question[
  5.2、在一组随机排列的数中找出第二小的，这个问题比上一个稍复杂，你能不能想出Θ(n)的算法？
]

同时维护最小值和第二小值即可.

#raw(read("assets/e2/ch11/s05/t02/main.c"), lang: "c", block: true)

#question[
  5.3、进一步泛化，在一组随机排列的数中找出第k小的，这个元素称为k-th Order Statistic。能想到的最直观的算法肯定是先把这些数排序然后取第k个，时间复杂度和排序算法相同，可以是Θ(nlgn)。这个问题虽然比前两个问题复杂，但它也有平均情况下时间复杂度是Θ(n)的算法，将上一节习题1的快速排序算法稍加修改就可以解决这个问题：

  ```c
  /* 从start到end之间找出第k小的元素 */
  int order_statistic(int start, int end, int k)
  {
  	用partition函数把序列分成两半，中间的pivot元素是序列中的第i个;
  	if (k == i)
  		返回找到的元素;
  	else if (k > i)
  		从后半部分找出第k-i小的元素并返回;
  	else
  		从前半部分找出第k小的元素并返回;
  }
  ```
  请编程实现这个算法。
]

`partition` 函数的实现见前文.

#raw(read("assets/e2/ch11/s05/t03/main.c"), lang: "c", block: true)

#question[
  6.1、本节的折半查找算法有一个特点：如果待查找的元素在数组中有多个则返回其中任意一个，以本节定义的数组`int a[8] = { 1, 2, 2, 2, 5, 6, 8, 9 };`为例，如果调用`binarysearch(2)`则返回3，即`a[3]`，而有些场合下要求这样的查找返回`a[1]`，也就是说，如果待查找的元素在数组中有多个则返回第一个。请修改折半查找算法实现这一特性。
]

#raw(read("assets/e2/ch11/s06/t01/main.c"), lang: "c", block: true)

#question[
  6.2、编写一个函数`double mysqrt(double y);`求y的正平方根，参数y是正实数。我们用折半查找来找这个平方根，在从0到y之间必定有一个取值是y的平方根，如果我们查找的数x比y的平方根小，则$x^2<y$，如果我们查找的数x比y的平方根大，则$x^2>y$，我们可以据此缩小查找范围，当我们查找的数足够准确时（比如满足$|x^2-y|<0.001$），就可以认为找到了y的平方根。思考一下这个算法需要迭代多少次？迭代次数的多少由什么因素决定？
]

#raw(read("assets/e2/ch11/s06/t02/main.c"), lang: "c", block: true)

假设 $y >= 1$，初始查找区间为 $[0, y]$。

每进行一次迭代，查找区间的长度都会缩小一半，经过 $n$ 次迭代，区间长度为：

$ L_n = y / 2^n $

根据题目的精度要求$ abs(x^2 - y) < 0.001 $

因为真实平方根也在当前区间中，
并且 $x$ 和 $sqrt(y)$ 都不超过 $y$，所以：

$ abs(x^2 - y) = abs(x - sqrt(y)) (x + sqrt(y)) $

当取区间中点时：

$ abs(x - sqrt(y)) <= y / 2^(n+1) $

又因为 $x + sqrt(y) <= 2y$，因此：

$ abs(x^2 - y) <= y^2 / 2^n $

为了保证达到精度，只需要：

$ y^2 / 2^n < 0.001 $

两边取以 2 为底的对数：

$ n > log_2 (y^2 / 0.001) $

迭代的次数和 y 和精度有关.

#question[
  6.3、编写一个函数`double mypow(double x, int n);`求x的n次方，参数n是正整数。最简单的算法是：
  ```c
  double product = 1;
  for (i = 0; i < n; i++)
  	product *= x;
  ```
  这个算法的时间复杂度是$Theta(n)$。其实有更好的办法，比如`mypow(x, 8)`，第一次循环算出$x dot x = x^2$，第二次循环算出$x^2 dot x^2 = x^4$，第三次循环算出$x^4 dot x^4 = x^8$。这样只需要三次循环，时间复杂度是$Theta(lg n)$。思考一下如果n不是2的整数次幂应该怎么处理。请分别用递归和循环实现这个算法。
]

#raw(read("assets/e2/ch11/s06/t03/main.c"), lang: "c", block: true)
