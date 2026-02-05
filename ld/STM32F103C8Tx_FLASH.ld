/* STM32F103C8T6 链接脚本 */
/* 从零开始编写 - 逐步添加 */

/* ========================================
   第一部分：ENTRY - 程序入口点
   ========================================

   Q: 这是做什么的？
   A: 告诉链接器，程序的入口点在哪里
      通常指向启动文件的 Reset_Handler
*/

ENTRY(Reset_Handler)

/* ========================================
   第二部分：MEMORY - 内存定义
   ========================================

   Q: 什么是内存定义？
   A: 告诉链接器，MCU 有哪些内存区域，地址和大小

   STM32F103C8T6 内存布局（已在数据手册验证）：
   - Flash: 0x08000000, 大小 = 64 KB
   - RAM:   0x20000000, 大小 = 20 KB

   数据来源: STM32F103C8 Datasheet (DM00041874)
   验证链接: https://www.st.com/resource/en/datasheet/stm32f103c8.pdf
*/

MEMORY
{
  FLASH (rx)  : ORIGIN = 0x08000000, LENGTH = 64K
  RAM   (xrw) : ORIGIN = 0x20000000, LENGTH = 20K
}

/* 属性说明：
   r = read   (可读)
   w = write  (可写)
   x = execute (可执行)

   FLASH (rx)  - 可读、可执行（代码放在这里）
   RAM (xrw)   - 可读、可写、可执行（数据、栈放在这里）
*/

/* ========================================
   第三部分：SECTIONS - 段定义
   ========================================

   Q: 什么是段（Section）？
   A: 程序的不同部分放在不同的段：
      - .text    : 代码
      - .rodata  : 只读数据（const字符串等）
      - .data    : 已初始化的全局变量
      - .bss     : 未初始化的全局变量
      - .stack   : 栈空间
*/

SECTIONS
{
  /* 中断向量表 - 必须放在Flash起始位置！ */
  .isr_vector :
  {
    KEEP(*(.isr_vector))     /* 中断向量表 - 必须用KEEP()防止被--gc-sections删除 */
    . = ALIGN(4);
  } > FLASH

  /* .text 段：代码 */
  .text :
  {
    /* 代码 */
    *(.text)
    *(.text*)

    /* 让链接器保持这些符号，即使它们看起来没被使用 */
    KEEP (*(.init))
    KEEP (*(.fini))

    /* C++ 析构函数（如果用C++） */
    *(.rodata)

    /* 对齐到4字节边界 */
    . = ALIGN(4);
  } > FLASH  /* 将 .text 段放在 Flash 中 */

  /* .data 段：已初始化的全局变量 */
  .data :
  {
    /* .data 段的起始地址（放在RAM中） */
    _sdata = .;

    *(.data)
    *(.data*)

    /* .data 段的结束地址 */
    _edata = .;
  } > RAM AT > FLASH
  /* ^^^ 注意这个语法！
     > RAM AT > FLASH 的含义：
     - 最终在 RAM 中运行（程序运行时访问）
     - 初始值在 Flash 中存储
     - 启动文件需要从 Flash 复制到 RAM
  */

  /* 在 Flash 中存储 .data 的位置（LMA - Load Memory Address） */
  _sidata = LOADADDR(.data);

  /* .bss 段：未初始化的全局变量 */
  .bss :
  {
    /* .bss 段的起始地址 */
    _sbss = .;

    *(.bss)
    *(COMMON)

    /* .bss 段的结束地址 */
    _ebss = .;
  } > RAM

  /* 栈空间 */
  ._stack :
  {
    . = ALIGN(8);
    . = . + 0x400;  /* 1KB 栈空间 */
    . = ALIGN(8);
    _estack = .;     /* 栈顶指针，启动文件会用到 */
  } > RAM

  /* 删除不需要的段 */
  /DISCARD/ :
  {
    libc.a ( * )
    libm.a ( * )
    libgcc.a ( * )
  }

  /* 检查段是否超出内存边界 */
  ASSERT(ORIGIN(RAM) + LENGTH(RAM) - _ebss >= 0x400, "Error: RAM overflow")
}
