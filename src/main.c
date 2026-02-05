/* 最简单版本 - 直接寄存器操作 */
int main(void) {
    /* RCC 基地址 */
    unsigned int *RCC_APB2ENR = (unsigned int *)0x40021018;
    /* GPIOC 基地址 */
    unsigned int *GPIOC_CRH = (unsigned int *)0x40011004;
    unsigned int *GPIOC_ODR = (unsigned int *)0x4001100C;
    
    /* 启用 GPIOC 时钟 */
    *RCC_APB2ENR = 0x00000010;  // Bit 4 = IOPCEN
    
    /* 配置 PC13 */
    *GPIOC_CRH &= ~(0xF << 20);  // 清除
    *GPIOC_CRH |= (0x3 << 20);     // 模式50MHz, 推挽输出
    
    /* 主循环 - 延时约500ms */
    volatile unsigned long i;
    while (1) {
        /* 点亮 LED */
        *GPIOC_ODR |= (1 << 13);

        /* 延时 - 约500ms (STM32F103 @ 8MHz内部时钟) */
        /* 每次循环约10个周期，需要4,000,000个周期 = 500ms */
        for (i = 0; i < 400000; i++) {
            __asm__ volatile ("nop");
            __asm__ volatile ("nop");
            __asm__ volatile ("nop");
            __asm__ volatile ("nop");
            __asm__ volatile ("nop");
            __asm__ volatile ("nop");
            __asm__ volatile ("nop");
            __asm__ volatile ("nop");
            __asm__ volatile ("nop");
            __asm__ volatile ("nop");
        }

        /* 熄灭 LED */
        *GPIOC_ODR &= ~(1 << 13);

        /* 延时 - 约500ms */
        for (i = 0; i < 400000; i++) {
            __asm__ volatile ("nop");
            __asm__ volatile ("nop");
            __asm__ volatile ("nop");
            __asm__ volatile ("nop");
            __asm__ volatile ("nop");
            __asm__ volatile ("nop");
            __asm__ volatile ("nop");
            __asm__ volatile ("nop");
            __asm__ volatile ("nop");
            __asm__ volatile ("nop");
        }
    }
}
