# ==============================================================================
# STM32F103C8T6 裸机 LED 闪烁 - CMake 配置文件
# ==============================================================================
# 这是我们的第一个 CMakeLists.txt，从零开始编写
# 目标：理解 CMake 如何组织嵌入式项目构建
# ==============================================================================

# ------------------------------------------------------------------------------
# 第一部分：CMake 版本要求
# ------------------------------------------------------------------------------
# Q: 为什么要指定 CMake 最低版本？
# A: 不同版本的 CMake 支持不同的功能和语法
#    我们使用 3.21+ 的新特性，所以要声明最低版本
#
# Q: 为什么要设置最低版本，而不是直接用最新版本？
# A: 兼容性！不是所有系统都有最新 CMake
#    Debian 11 可能只有 CMake 3.18，Ubuntu 20.04 是 3.16
#    设置 3.21 意味着：你的系统至少要有这个版本
#
# 参考: https://repology.org/project/cmake/versions
cmake_minimum_required(VERSION 3.21)

# ------------------------------------------------------------------------------
# 第二部分：项目声明
# ------------------------------------------------------------------------------
# Q: project() 命令做什么？
# A: 设置项目名称，并创建一些有用的变量
#
# 执行后，CMake 会自动创建这些变量：
# - PROJECT_NAME:         "f103_blink"
# - PROJECT_VERSION:      "1.0.0"
# - PROJECT_DESCRIPTION:  "STM32F103C8T6 裸机 LED 闪烁"
# - PROJECT_SOURCE_DIR:   项目根目录
# - PROJECT_BINARY_DIR:   构建目录 (build/)
#
project(f103_blink
    VERSION 1.0.0
    DESCRIPTION "STM32F103C8T6 裸机 LED 闪烁项目"
    LANGUAGES C ASM
)

# 注意：LANGUAGES C ASM 表示我们要使用 C 和汇编
# 这很重要！因为启动文件 .s 是汇编代码

# ------------------------------------------------------------------------------
# 第三部分：语言标准设置
# ------------------------------------------------------------------------------
# Q: 为什么要设置语言标准？
# A: C 语言有多个标准：C89, C99, C11, C17...
#    不同标准支持不同的特性
#    嵌入式常用 C11（支持原子操作等）
#
# Q: 为什么要设置 C_STANDARD_REQUIRED？
# A: 如果编译器不支持 C11，则报错而不是降级到 C99
#    这样我们可以明确知道编译器是否满足要求
#
set(CMAKE_C_STANDARD 11)
set(CMAKE_C_STANDARD_REQUIRED ON)

# Q: 为什么要禁用 GNU 扩展？
# A: GNU 扩展（如 // 注释、typeof）不是标准 C
#    禁用后，代码更可移植
#    但如果你需要 GNU 扩展（如 __attribute__），可以设为 ON
#
set(CMAKE_C_EXTENSIONS OFF)

# ------------------------------------------------------------------------------
# 第四部分：MCU 特定编译选项
# ------------------------------------------------------------------------------
# Q: 什么是 MCU 特定选项？
# A: ARM Cortex-M 有不同的内核型号，需要不同的编译选项
#
# STM32F103C8T6 使用 Cortex-M3:
# - -mcpu=cortex-m3:   指定 CPU 类型
# - -mthumb:           使用 Thumb 指令集（16位指令，节省 Flash）
#
set(MCU_OPTIONS
    -mcpu=cortex-m3
    -mthumb
)

# 对比其他 MCU 的选项：
# STM32F303 (Cortex-M4F): -mcpu=cortex-m4 -mthumb -mfpu=fpv4-sp-d16 -mfloat-abi=hard
# STM32F407 (Cortex-M4F): -mcpu=cortex-m4 -mthumb -mfpu=fpv4-sp-d16 -mfloat-abi=hard
# RA6M3 (Cortex-M33):    -mcpu=cortex-m33 -mthumb -mfpu=fpv5-sp-d16 -mfloat-abi=hard
# RP2040 (Cortex-M0+):   -mcpu=cortex-m0plus -mthumb

# ------------------------------------------------------------------------------
# 第五部分：优化选项
# ------------------------------------------------------------------------------
# Q: 什么是编译器优化？
# A: 编译器可以优化代码大小和速度，但可能影响调试
#
# 优化级别说明：
# - -O0: 无优化，编译快，调试方便，代码大且慢
# - -Og: 为调试优化（推荐！）平衡调试和性能
# - -Os: 为大小优化，牺牲速度
# - -O2: 标准优化，平衡大小和速度
# - -O3: 最大优化，可能增加代码大小
#
# 我们使用生成器表达式，根据构建类型选择优化级别：
# $<$<CONFIG:Debug>:-Og>  → Debug 配置使用 -Og
# Release 默认使用 -O2（CMake 内置）
# MinSizeRel 默认使用 -Os（CMake 内置）
#
set(OPTIMIZATION_OPTIONS
    $<$<CONFIG:Debug>:-O0>
)

# ------------------------------------------------------------------------------
# 第六部分：额外编译选项
# ------------------------------------------------------------------------------
# Q: 这些选项做什么？
# A: -ffunction-sections 和 -fdata-sections 将每个函数和变量放到独立的段
#    配合链接器的 --gc-sections，可以删除未使用的代码
#
# 示例：
# 编译前: main.c, unused_func() 都在 .text 段
# 编译后: main() 在 .text.main, unused_func() 在 .text.unused_func
# 链接时: 如果 unused_func() 没被调用，--gc-sections 会删除它
#
set(EXTRA_OPTIONS
    -ffunction-sections
    -fdata-sections
)

# ------------------------------------------------------------------------------
# 第七部分：调试信息选项
# ------------------------------------------------------------------------------
# Q: 调试信息是做什么的？
# A: GDB 需要调试信息才能：
#    - 显示变量名（而不是地址）
#    - 设置断点
#    - 查看调用栈
#
# 调试级别说明：
# - -g:  基本调试信息
# - -g1: 最少信息（只有回溯需要的）
# - -g2: 标准（默认）
# - -g3: 最大信息（包含宏定义、类型定义等）
#
# 调试格式说明：
# - -gdwarf-2: DWARF 2 格式（兼容性最好）
# - -gdwarf-3: DWARF 3 格式（更多特性）
# - -gdwarf-4: DWARF 4 格式（最新）
#
# 注意：probe-rs 和 GDB 对 DWARF 2 支持最好
#
set(DEBUG_INFO_OPTIONS
    -g3
    -gdwarf-2
)

# ------------------------------------------------------------------------------
# 第八部分：依赖信息生成选项
# ------------------------------------------------------------------------------
# Q: 什么是依赖信息？
# A: Make 需要知道 .c 文件依赖哪些 .h 文件
#    这样当 .h 文件改变时，Make 会重新编译 .c 文件
#
# 选项说明：
# - -MMD: 生成 .d 文件（依赖信息文件）
# - -MP:  为每个依赖添加 phony target（避免删除头文件时报错）
# - -MF $(@:%.o=%.d): 指定 .d 文件名
#
# 示例：
# 编译 main.c → main.o 和 main.d
# main.d 内容：main.o: main.c stm32f103xx.h rcc.h
# 如果 stm32f103xx.h 改变，Make 知道要重新编译 main.c
#
set(DEPENDENCY_INFO_OPTIONS
    -MMD
    -MP
    -MF "$(@:%.o=%.d)"
)

# ------------------------------------------------------------------------------
# 第九部分：应用全局编译选项
# ------------------------------------------------------------------------------
# Q: 为什么要分多个变量？
# A: 清晰！便于后续针对不同目标（executable/library）应用不同选项
#
# add_compile_options(): 为所有目标添加编译选项
# target_compile_options(): 为特定目标添加编译选项（后面会用到）
#
add_compile_options(
    ${MCU_OPTIONS}           # MCU 类型
    ${EXTRA_OPTIONS}         # 函数/数据段分离
    ${DEBUG_INFO_OPTIONS}    # 调试信息
    ${DEPENDENCY_INFO_OPTIONS}  # 依赖信息
    ${OPTIMIZATION_OPTIONS}  # 优化级别
)

# ------------------------------------------------------------------------------
# 第十部分：链接选项
# ------------------------------------------------------------------------------
# Q: 链接选项是什么？
# A: 链接器（ld）需要的选项，不同于编译选项
#
# 重要说明：
# - MCU 选项也要传给链接器！
# - -specs=nano.specs: 使用 newlib-nano（精简版 C 库）
# - -T${CMAKE_SOURCE_DIR}/ld/STM32F103C8Tx_FLASH.ld: 指定链接脚本
# - -Wl,-Map=${PROJECT_NAME}.map,--cref: 生成 .map 文件
# - -Wl,--gc-sections: 删除未使用的段
#
add_link_options(
    ${MCU_OPTIONS}
    -specs=nano.specs
    -T${CMAKE_SOURCE_DIR}/ld/STM32F103C8Tx_FLASH.ld
    -Wl,-Map=${PROJECT_NAME}.map,--cref
    -Wl,--gc-sections
)

# ------------------------------------------------------------------------------
# 第十一部分：链接标准库
# ------------------------------------------------------------------------------
# Q: 为什么要链接标准库？
# A: 即使我们不用 printf，启动代码也可能需要 syscalls
#
# 库说明：
# - -lc:  C 标准库（memcpy, strlen 等）
# - -lm:  数学库（sin, cos 等，虽然我们可能不用）
# - -lnosys: 提供系统调用的空实现（_read, _write 等）
#
# 注意顺序很重要！gcc 的链接器是单遍扫描，先被链接的库优先
#
link_libraries(-lc -lm -lnosys)

# ------------------------------------------------------------------------------
# 第十二部分：定义可执行文件
# ------------------------------------------------------------------------------
# Q: add_executable 做什么？
# A: 创建一个可执行文件目标（.elf 文件）
#
# 语法说明：
# - ${PROJECT_NAME}.elf: 输出文件名（f103_blink.elf）
# - 后面跟着源文件列表
#
# 注意：我们还没有写 main.c 和 startup_stm32f103xb.s
# 所以下面的文件还不存在，稍后我们会创建
#
add_executable(${PROJECT_NAME}.elf
    src/main.c
    startup/startup_stm32f103xb.s
)

# ------------------------------------------------------------------------------
# 第十三部分：包含目录
# ------------------------------------------------------------------------------
# Q: target_include_directories 做什么？
# A: 为特定目标添加头文件搜索路径
#
# 可见性说明：
# - PRIVATE:   只在这个目标内使用（外部目标看不到）
# - PUBLIC:    这个目标和链接这个目标的目标都能使用
# - INTERFACE: 只有链接这个目标的目标能使用
#
# 我们使用 PRIVATE，因为这是最终可执行文件，不会被其他目标链接
#
target_include_directories(${PROJECT_NAME}.elf
PRIVATE
    include
)

# ------------------------------------------------------------------------------
# 第十四部分：额外的编译警告
# ------------------------------------------------------------------------------
# Q: 为什么要启用警告？
# A: 尽早发现潜在错误！
#
# 警告说明：
# - -Wall:   启用所有常用警告
# - -Wextra: 启用额外的警告（Wall 没覆盖的）
# - -Wshadow: 警告局部变量遮蔽全局变量
# - -Wconversion: 警告隐式类型转换
# - -Wdouble-promotion: 警告 double 到 float 的提升（float 运算变成 double）
#
target_compile_options(${PROJECT_NAME}.elf
PRIVATE
    -Wall
    -Wextra
    -Wshadow
    -Wconversion
    -Wdouble-promotion
)

# ------------------------------------------------------------------------------
# 第十五部分：定义工具路径
# ------------------------------------------------------------------------------
# Q: 为什么要手动定义这些？
# A: 交叉编译时，CMake 可能不会自动设置这些变量
#
# find_program: 在系统中查找工具
#
find_program(CMAKE_SIZE_UTIL arm-none-eabi-size)
find_program(CMAKE_OBJCOPY arm-none-eabi-objcopy)

# ------------------------------------------------------------------------------
# 第十六部分：生成 .hex 和 .bin 文件
# ------------------------------------------------------------------------------
# Q: 为什么要生成多种格式？
# A: 不同工具使用不同格式：
#    - .elf: 用于调试（GDB）
#    - .hex: 用于 ST-Link Utility、Flash Loader
#    - .bin: 用于 probe-rs、raw 编程器
#
# Q: add_custom_command 是什么？
# A: 添加自定义构建命令，在构建完成后执行
#
# 命令说明：
# - POST_BUILD: 在目标构建完成后执行
# - COMMAND: 要执行的命令
# - ${CMAKE_SIZE_UTIL}: size 工具路径
# - ${CMAKE_OBJCOPY}: objcopy 工具路径
# - -O ihex: 输出 Intel HEX 格式
# - -O binary: 输出原始二进制格式
#
add_custom_command(TARGET ${PROJECT_NAME}.elf
    POST_BUILD
    COMMAND ${CMAKE_SIZE_UTIL} ${PROJECT_NAME}.elf
    COMMAND ${CMAKE_OBJCOPY} -O ihex ${PROJECT_NAME}.elf ${PROJECT_NAME}.hex
    COMMAND ${CMAKE_OBJCOPY} -O binary ${PROJECT_NAME}.elf ${PROJECT_NAME}.bin
)

# CMAKE_SIZE_UTIL 输出示例：
#   text    data    bss     dec     hex filename
#   1048     212    1024    2284     8ec f103_blink.elf
#
# 解释：
# - text:  代码段大小（Flash）
# - data:  已初始化数据大小（Flash + RAM）
# - bss:   未初始化数据大小（RAM）
# - dec:   总大小（十进制）
# - hex:   总大小（十六进制）

# ==============================================================================
# CMakeLists.txt 编写完成！
# ==============================================================================
# 下一步：
# 1. 创建 main.c（源代码）
# 2. 创建 startup_stm32f103xb.s（启动文件）
# 3. 创建 include/ 目录（头文件）
# 4. 构建项目
# ==============================================================================
