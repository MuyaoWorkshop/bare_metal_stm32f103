# STM32F103C8T6 裸机LED闪烁项目

从零开始的裸机嵌入式项目，使用CMake + ARM GCC + 自写启动文件实现。

## 项目概述

这是一个最小化的STM32F103C8T6裸机项目，实现PC13 LED闪烁功能。项目展示了如何不依赖HAL库，直接使用寄存器控制MCU外设。

## 硬件

- **MCU**：STM32F103C8T6
- **调试器**：J-Link
- **工具**：probe-rs 0.31.0
- **开发板**：自定义板子（BOOT0接GND）

## 功能

- ✅ PC13 LED闪烁（周期约1.2秒）
- ✅ 基于寄存器的GPIO控制
- ✅ 完整的CMake构建系统
- ✅ 手写启动文件和链接脚本

## 技术栈

- **编译器**：arm-none-eabi-gcc 14.2.1
- **构建工具**：CMake 4.1.1
- **调试/烧录**：probe-rs

## 项目结构

```
f103_blink/
├── CMakeLists.txt              # 主构建配置
├── cmake/
│   └── arm-none-eabi-gcc.cmake # 工具链文件
├── ld/
│   └── STM32F103C8Tx_FLASH.ld  # 链接脚本
├── startup/
│   └── startup_stm32f103xb.s   # 启动文件（向量表+Reset_Handler）
├── src/
│   ├── main.c                  # LED闪烁主程序
│   └── main_pc13_only.c        # PC13专用版本（带详细注释）
└── build/                      # 构建输出目录（.gitignore）
    ├── f103_blink.elf          # ELF可执行文件
    ├── f103_blink.hex          # Intel HEX格式
    └── f103_blink.bin          # 二进制格式
```

## 快速开始

### 1. 编译

```bash
cd bare-metal-projects/f103_blink
mkdir -p build && cd build
cmake -DCMAKE_TOOLCHAIN_FILE=../cmake/arm-none-eabi-gcc.cmake ..
make
```

### 2. 烧录

```bash
# 烧录并自动复位
probe-rs download --chip STM32F103C8 f103_blink.elf
probe-rs reset --chip STM32F103C8

# 或使用run命令（烧录+启动）
probe-rs run --chip STM32F103C8 f103_blink.elf
```

## 技术要点

### 1. 向量表链接问题（关键修复）

**问题**：`.isr_vector`段被`--gc-sections`删除，导致CPU无法启动。

**解决**：在链接脚本中单独定义`.isr_vector`段并使用`KEEP()`保护：

```ld
SECTIONS
{
  .isr_vector :
  {
    KEEP(*(.isr_vector))  /* 防止被--gc-sections删除 */
    . = ALIGN(4);
  } > FLASH

  .text :
  {
    *(.text)
    *(.text*)
    ...
  } > FLASH
}
```

### 2. 启动流程

```
CPU上电
  ↓
读取0x08000000 → 栈顶指针（_estack = 0x20000400）
  ↓
读取0x08000004 → 复位向量（Reset_Handler）
  ↓
Reset_Handler:
  - 复制.data段（Flash → RAM）
  - 清零.bss段（RAM）
  ↓
跳转到main()
```

### 3. GPIO寄存器操作

```c
// 1. 启用GPIOC时钟
*RCC_APB2ENR = 0x00000010;  // Bit 4 = IOPCEN

// 2. 配置PC13为推挽输出，50MHz
*GPIOC_CRH &= ~(0xF << 20);  // 清除配置
*GPIOC_CRH |= (0x3 << 20);    // 模式50MHz, 推挽

// 3. 控制LED
*GPIOC_ODR |= (1 << 13);     // 点亮（PC13=1）
*GPIOC_ODR &= ~(1 << 13);    // 熄灭（PC13=0）
```

## 固件信息

- **代码大小**：568字节（text段）
- **数据段**：0字节
- **BSS段**：1024字节
- **总大小**：1592字节

## 调试工具

### 查看段信息

```bash
arm-none-eabi-readelf -S f103_blink.elf
```

### 查看向量表

```bash
arm-none-eabi-objdump -s -j .isr_vector f103_blink.elf
```

### 反汇编

```bash
arm-none-eabi-objdump -d f103_blink.elf
```

### 查看符号表

```bash
arm-none-eabi-nm -n f103_blink.elf
```

## 重要说明

### BOOT引脚配置

- **BOOT0 = 0**（接GND）：从主Flash启动（0x08000000）✅ 正确
- **BOOT0 = 1**（接3.3V）：从系统存储器启动

如果烧录后程序未自动运行：
1. 检查BOOT0是否为0V
2. 按RESET按钮复位MCU
3. 或使用 `probe-rs reset --chip STM32F103C8`

### LED极性

本项目配置为**高电平点亮**：
- PC13 → LED正极 → GND
- PC13=1 点亮，PC13=0 熄灭

## 参考资料

- [STM32F103参考手册（RM0008）](https://www.st.com/resource/en/reference_manual/rm0008-stm32f101xx-stm32f102xx-stm32f103xx-stm32f105xx-and-stm32f107xx-advanced-armbased-32bit-mcus-stmicroelectronics.pdf)
- [ARM Cortex-M3技术手册（DDI0337）](https://developer.arm.com/documentation/ddi0337/latest/)
- [The most thoroughly commented embedded CMakeLists](https://dnedic.github.io/blog/the-most-thoroughly-commented-embedded-cmakelists/)
- [probe-rs文档](https://probe.rs/docs/)


