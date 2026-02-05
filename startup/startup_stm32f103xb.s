/* ==============================================================================
 * STM32F103xB 启动文件 - 从零编写
 * ==============================================================================
 *
 * 📚 学习目标：
 * 1. 理解 Cortex-M3 的启动流程
 * 2. 理解向量表的作用
 * 3. 手动实现 .data 段复制和 .bss 段清零
 * 4. 理解栈指针初始化
 *
 * ⚙️ 适用芯片：
 * - STM32F103C8  (64KB Flash, 20KB RAM) - Blue Pill
 * - STM32F103CB  (128KB Flash, 20KB RAM)
 * - STM32F103R8  (64KB Flash, 20KB RAM)
 *
 * 📖 参考文档：
 * - ARM Cortex-M3 技术手册 (DDI0337)
 * - STM32F103 参考手册 (RM0008)
 * - PM0056: STM32F10xxx 编程手册
 *
 * ============================================================================== */

    .syntax unified             /* 统一汇编语法（ARM 汇编有两种语法） */
    .cpu cortex-m3              /* 指定 CPU 类型 */
    .fpu softvfp                /* 软件浮点（Cortex-M3 无 FPU） */
    .thumb                     /* 使用 Thumb 指令集（16位指令，省 Flash） */

/* ==============================================================================
 * 第一部分：向量表定义
 * ==============================================================================
 *
 * ❓ 什么是向量表？
 * A: 向量表是一个函数指针数组，每个指针指向一个中断服务程序（ISR）
 *
 * 📍 位置：从 Flash 的起始地址 0x08000000 开始
 * 📏 大小：Cortex-M3 最多支持 256 个中断向量
 *
 * 🔍 CPU 上电后发生了什么？
 * 1. CPU 从 0x08000000 读取第一个字（栈顶地址）
 * 2. CPU 从 0x08000004 读取第二个字（复位向量）
 * 3. CPU 跳转到复位向量指向的地址（Reset_Handler）
 * 4. 开始执行 Reset_Handler 中的代码
 *
 * 内存布局示意：
 * ┌────────────────────────────────────┐
 * │ 0x08000000: 0x20005000            │ ← 栈顶指针（_estack）
 * │ 0x08000004: Reset_Handler         │ ← 复位向量
 * │ 0x08000008: NMI_Handler           │ ← NMI 向量
 * │ 0x0800000C: HardFault_Handler     │ ← HardFault 向量
 * │ ...                              │
 * └────────────────────────────────────┘
 * ============================================================================== */

    .section .isr_vector, "a", %progbits  /* 定义段：.isr_vector，可分配 */
    .align 4                            /* 4 字节对齐（每个向量 4 字节） */
    .global g_pfnVectors                 /* 声明全局符号，链接器可见 */
    .global _estack                      /* 导出栈顶指针符号 */

/*------------------------------------------------------------------------------
 * 向量表起始
 *------------------------------------------------------------------------------*/
g_pfnVectors:
    .word _estack                        /* 【第0个向量】栈顶指针（不是地址！） */
                                        /* _estack 在链接脚本中定义 */

/*------------------------------------------------------------------------------
 * Cortex-M3 异常向量（标准，所有 Cortex-M 都有）
 *------------------------------------------------------------------------------*/

    .word Reset_Handler                  /* 【1】复位向量 */
    .word NMI_Handler                    /* 【2】NMI（不可屏蔽中断） */
    .word HardFault_Handler              /* 【3】HardFault（硬件错误） */
    .word MemManage_Handler              /* 【4】MemManage（内存管理错误） */
    .word BusFault_Handler               /* 【5】BusFault（总线错误） */
    .word UsageFault_Handler             /* 【6】UsageFault（用法错误） */
    .word 0                              /* 【7】保留 */
    .word 0                              /* 【8】保留 */
    .word 0                              /* 【9】保留 */
    .word 0                              /* 【10】保留 */
    .word SVC_Handler                    /* 【11】SVCall（系统服务调用） */
    .word DebugMon_Handler               /* 【12】Debug Monitor */
    .word 0                              /* 【13】保留 */
    .word PendSV_Handler                 /* 【14】PendSV（可挂起系统调用） */
    .word SysTick_Handler                /* 【15】SysTick（系统定时器） */

/*------------------------------------------------------------------------------
 * STM32F103 外部中断向量（芯片特定）
 *------------------------------------------------------------------------------*/

    /* 外部中断 0-67 (STM32F103 有 68 个外部中断) */
    .word WWDG_IRQHandler            /* 【16】Window Watchdog */
    .word PVD_IRQHandler             /* 【17】PVD through EXTI Line detect */
    .word TAMPER_IRQHandler          /* 【18】Tamper */
    .word RTC_IRQHandler             /* 【19】RTC */
    .word FLASH_IRQHandler           /* 【20】Flash */
    .word RCC_IRQHandler             /* 【21】RCC */
    .word EXTI0_IRQHandler           /* 【22】EXTI Line 0 */
    .word EXTI1_IRQHandler           /* 【23】EXTI Line 1 */
    .word EXTI2_IRQHandler           /* 【24】EXTI Line 2 */
    .word EXTI3_IRQHandler           /* 【25】EXTI Line 3 */
    .word EXTI4_IRQHandler           /* 【26】EXTI Line 4 */
    .word DMA1_Channel1_IRQHandler   /* 【27】DMA1 Channel 1 */
    .word DMA1_Channel2_IRQHandler   /* 【28】DMA1 Channel 2 */
    .word DMA1_Channel3_IRQHandler   /* 【29】DMA1 Channel 3 */
    .word DMA1_Channel4_IRQHandler   /* 【30】DMA1 Channel 4 */
    .word DMA1_Channel5_IRQHandler   /* 【31】DMA1 Channel 5 */
    .word DMA1_Channel6_IRQHandler   /* 【32】DMA1 Channel 6 */
    .word DMA1_Channel7_IRQHandler   /* 【33】DMA1 Channel 7 */
    .word ADC1_2_IRQHandler          /* 【34】ADC1 and ADC2 */
    .word USB_HP_CAN1_TX_IRQHandler  /* 【35】USB High Priority or CAN1 TX */
    .word USB_LP_CAN1_RX0_IRQHandler /* 【36】USB Low Priority or CAN1 RX0 */
    .word CAN1_RX1_IRQHandler        /* 【37】CAN1 RX1 */
    .word CAN1_SCE_IRQHandler        /* 【38】CAN1 SCE */
    .word EXTI9_5_IRQHandler         /* 【39】EXTI Line 9..5 */
    .word TIM1_BRK_IRQHandler        /* 【40】TIM1 Break */
    .word TIM1_UP_IRQHandler         /* 【41】TIM1 Update */
    .word TIM1_TRG_COM_IRQHandler    /* 【42】TIM1 Trigger and Commutation */
    .word TIM1_CC_IRQHandler         /* 【43】TIM1 Capture Compare */
    .word TIM2_IRQHandler            /* 【44】TIM2 */
    .word TIM3_IRQHandler            /* 【45】TIM3 */
    .word TIM4_IRQHandler            /* 【46】TIM4 */
    .word I2C1_EV_IRQHandler         /* 【47】I2C1 Event */
    .word I2C1_ER_IRQHandler         /* 【48】I2C1 Error */
    .word I2C2_EV_IRQHandler         /* 【49】I2C2 Event */
    .word I2C2_ER_IRQHandler         /* 【50】I2C2 Error */
    .word SPI1_IRQHandler            /* 【51】SPI1 */
    .word SPI2_IRQHandler            /* 【52】SPI2 */
    .word USART1_IRQHandler          /* 【53】USART1 */
    .word USART2_IRQHandler          /* 【54】USART2 */
    .word USART3_IRQHandler          /* 【55】USART3 */
    .word EXTI15_10_IRQHandler       /* 【56】EXTI Line 15..10 */
    .word RTCAlarm_IRQHandler        /* 【57】RTC Alarm through EXTI Line */
    .word USBWakeUp_IRQHandler       /* 【58】USB Wakeup from suspend */
    .word TIM8_BRK_IRQHandler        /* 【59】TIM8 Break (F103xB 中不存在) */
    .word TIM8_UP_IRQHandler         /* 【60】TIM8 Update (F103xB 中不存在) */
    .word TIM8_TRG_COM_IRQHandler    /* 【61】TIM8 Trigger Commutation (F103xB 中不存在) */
    .word TIM8_CC_IRQHandler         /* 【62】TIM8 Capture Compare (F103xB 中不存在) */
    .word ADC3_IRQHandler            /* 【63】ADC3 (F103xB 中不存在) */
    .word FSMC_IRQHandler            /* 【64】FSMC (F103xB 中不存在) */
    .word SDIO_IRQHandler            /* 【65】SDIO (F103xB 中不存在) */
    .word TIM5_IRQHandler            /* 【66】TIM5 */
    .word SPI3_IRQHandler            /* 【67】SPI3 */
    .word UART4_IRQHandler           /* 【68】UART4 */
    .word UART5_IRQHandler           /* 【69】UART5 */
    .word TIM6_IRQHandler            /* 【70】TIM6 */
    .word TIM7_IRQHandler            /* 【71】TIM7 */
    .word DMA2_Channel1_IRQHandler   /* 【72】DMA2 Channel 1 */
    .word DMA2_Channel2_IRQHandler   /* 【73】DMA2 Channel 2 */
    .word DMA2_Channel3_IRQHandler   /* 【74】DMA2 Channel 3 */
    .word DMA2_Channel4_5_IRQHandler /* 【75】DMA2 Channel 4 & 5 */

/*------------------------------------------------------------------------------
 * 向量表结束
 *------------------------------------------------------------------------------*/

    .size g_pfnVectors, . - g_pfnVectors  /* 计算向量表大小 */

/* ==============================================================================
 * 第二部分：复位处理程序 - 启动流程的核心
 * ==============================================================================
 *
 * 🔄 Reset_Handler 做什么？
 * 1. 复制 .data 段从 Flash 到 RAM
 * 2. 清零 .bss 段
 * 3. 调用 SystemInit（系统初始化，可选）
 * 4. 跳转到 main()
 * 5. 如果 main() 返回，进入死循环
 *
 * 📊 内存布局（由链接脚本定义）：
 *
 * Flash:
 *   0x08005000 (_sidata): .data 的初始值
 *
 * RAM:
 *   0x20000000 (_sdata): .data 段起始
 *   0x20000100 (_edata): .data 段结束
 *   0x20000100 (_sbss): .bss 段起始
 *   0x20000500 (_ebss): .bss 段结束
 *   0x20005000 (_estack): 栈顶
 * ============================================================================== */

    .section .text.Reset_Handler
    .global Reset_Handler
    .type Reset_Handler, %function
Reset_Handler:

/*------------------------------------------------------------------------------
 * 步骤 1: 复制 .data 段从 Flash 到 RAM
 *------------------------------------------------------------------------------*/

    /* 伪代码解释：
     * for (src = &_sidata, dst = &_sdata; dst != &_edata; src++, dst++)
     *     *dst = *src;
     */

    ldr r0, =_sdata          /* r0: 目标地址 (RAM) */
    ldr r1, =_edata          /* r1: 结束地址 (RAM) */
    ldr r2, =_sidata         /* r2: 源地址 */

CopyDataLoop:
    cmp r0, r1               /* 比较当前地址和结束地址 */
    bge EndCopyData          /* 如果 r0 >= r1，结束复制 */
    ldr r3, [r2], #4         /* 从 Flash 读取 4 字节，r2 += 4 */
    str r3, [r0], #4         /* 写入到 RAM，r0 += 4 */
    b CopyDataLoop           /* 继续循环 */

EndCopyData:

/*------------------------------------------------------------------------------
 * 步骤 2: 清零 .bss 段
 *------------------------------------------------------------------------------*/

    /* 伪代码解释：
     * for (ptr = &_sbss; ptr != &_ebss; ptr++)
     *     *ptr = 0;
     */

    ldr r0, =_sbss           /* r0 = .bss 段起始地址 */
    ldr r1, =_ebss           /* r1 = .bss 段结束地址 */
    movs r2, #0              /* r3 = 0 (要写入的值) */

LoopFillZerobss:
    cmp r0, r1               /* 比较当前地址和结束地址 */
    bge EndFillZerobss       /* 如果 r0 >= r1，结束清零 */
    str r2, [r0], #4         /* 写入 0，r0 += 4 */
    b LoopFillZerobss        /* 继续循环 */

EndFillZerobss:

/*------------------------------------------------------------------------------
 * 步骤 3: 调用 SystemInit（可选）
 *------------------------------------------------------------------------------*/

    /* SystemInit 是 STM32 的系统初始化函数
     * 通常做以下事情：
     * - 重置 RCC 时钟配置
     * - 配置 Flash 延迟
     * - 禁用所有中断
     *
     * 注意：我们这里跳过，直接在 main() 中配置
     */
    // bl SystemInit           /* 如果有 SystemInit 函数，取消注释 */

/*------------------------------------------------------------------------------
 * 步骤 4: 跳转到 main()
 *------------------------------------------------------------------------------*/

    bl main                   /* 分支链接到 main()，保存返回地址 */

/*------------------------------------------------------------------------------
 * 步骤 5: main() 返回后的死循环
 *------------------------------------------------------------------------------*/

    /* 如果 main() 返回（嵌入式程序不应该返回），进入死循环 */
Forever:
    b Forever                 /* 无限跳转到自己（死循环） */

    .size Reset_Handler, . - Reset_Handler

/* ==============================================================================
 * 第三部分：中断处理程序（弱定义）
 * ==============================================================================
 *
 * ❓ 什么是弱定义（weak）？
 * A: 弱定义允许用户在 C 代码中覆盖这些函数
 *
 * 示例：
 *   startup.s:  void EXTI0_IRQHandler() { while(1); }  // 弱定义
 *   main.c:     void EXTI0_IRQHandler() { LED_toggle(); }  // 强定义，覆盖上面
 *
 * 🔍 如果没有定义，会发生什么？
 * → 使用这里的默认实现：死循环
 *
 * 💡 为什么要这样设计？
 * → 用户可以选择性地实现需要的中断，不需要的都使用默认死循环
 * ============================================================================== */

    .section .text.Default_Handler,"ax",%progbits
Default_Handler:
Infinite_Loop:
    b Infinite_Loop           /* 死循环 */
    .size Default_Handler, . - Default_Handler

/*------------------------------------------------------------------------------
 * 默认中断处理宏
 *------------------------------------------------------------------------------*/

    .macro IRQHandler handler_name
    .weak \handler_name       /* 弱定义 */
    .thumb_set \handler_name, Default_Handler  /* 设置为指向 Default_Handler */
    .endm

/*------------------------------------------------------------------------------
 * 为所有中断定义弱定义
 *------------------------------------------------------------------------------*/

    /* Cortex-M3 标准异常 */
    IRQHandler NMI_Handler
    IRQHandler HardFault_Handler
    IRQHandler MemManage_Handler
    IRQHandler BusFault_Handler
    IRQHandler UsageFault_Handler
    IRQHandler SVC_Handler
    IRQHandler DebugMon_Handler
    IRQHandler PendSV_Handler
    IRQHandler SysTick_Handler

    /* STM32F103 外部中断 */
    IRQHandler WWDG_IRQHandler
    IRQHandler PVD_IRQHandler
    IRQHandler TAMPER_IRQHandler
    IRQHandler RTC_IRQHandler
    IRQHandler FLASH_IRQHandler
    IRQHandler RCC_IRQHandler
    IRQHandler EXTI0_IRQHandler
    IRQHandler EXTI1_IRQHandler
    IRQHandler EXTI2_IRQHandler
    IRQHandler EXTI3_IRQHandler
    IRQHandler EXTI4_IRQHandler
    IRQHandler DMA1_Channel1_IRQHandler
    IRQHandler DMA1_Channel2_IRQHandler
    IRQHandler DMA1_Channel3_IRQHandler
    IRQHandler DMA1_Channel4_IRQHandler
    IRQHandler DMA1_Channel5_IRQHandler
    IRQHandler DMA1_Channel6_IRQHandler
    IRQHandler DMA1_Channel7_IRQHandler
    IRQHandler ADC1_2_IRQHandler
    IRQHandler USB_HP_CAN1_TX_IRQHandler
    IRQHandler USB_LP_CAN1_RX0_IRQHandler
    IRQHandler CAN1_RX1_IRQHandler
    IRQHandler CAN1_SCE_IRQHandler
    IRQHandler EXTI9_5_IRQHandler
    IRQHandler TIM1_BRK_IRQHandler
    IRQHandler TIM1_UP_IRQHandler
    IRQHandler TIM1_TRG_COM_IRQHandler
    IRQHandler TIM1_CC_IRQHandler
    IRQHandler TIM2_IRQHandler
    IRQHandler TIM3_IRQHandler
    IRQHandler TIM4_IRQHandler
    IRQHandler I2C1_EV_IRQHandler
    IRQHandler I2C1_ER_IRQHandler
    IRQHandler I2C2_EV_IRQHandler
    IRQHandler I2C2_ER_IRQHandler
    IRQHandler SPI1_IRQHandler
    IRQHandler SPI2_IRQHandler
    IRQHandler USART1_IRQHandler
    IRQHandler USART2_IRQHandler
    IRQHandler USART3_IRQHandler
    IRQHandler EXTI15_10_IRQHandler
    IRQHandler RTCAlarm_IRQHandler
    IRQHandler USBWakeUp_IRQHandler
    IRQHandler TIM8_BRK_IRQHandler
    IRQHandler TIM8_UP_IRQHandler
    IRQHandler TIM8_TRG_COM_IRQHandler
    IRQHandler TIM8_CC_IRQHandler
    IRQHandler ADC3_IRQHandler
    IRQHandler FSMC_IRQHandler
    IRQHandler SDIO_IRQHandler
    IRQHandler TIM5_IRQHandler
    IRQHandler SPI3_IRQHandler
    IRQHandler UART4_IRQHandler
    IRQHandler UART5_IRQHandler
    IRQHandler TIM6_IRQHandler
    IRQHandler TIM7_IRQHandler
    IRQHandler DMA2_Channel1_IRQHandler
    IRQHandler DMA2_Channel2_IRQHandler
    IRQHandler DMA2_Channel3_IRQHandler
    IRQHandler DMA2_Channel4_5_IRQHandler

/* ==============================================================================
 * 结束
 * ============================================================================== */
