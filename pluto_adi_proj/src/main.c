#include "xgpiops.h"
#include "xuartps.h"
#include "xparameters.h"
#include "xil_cache.h"

#include "FreeRTOS.h"
#include "task.h"
#include "xspips.h"
#include <stdio.h>

#define LED_PIN 15
#define UART_DEVICE_ID XPAR_XUARTPS_0_DEVICE_ID
#define SPI_DEVICE_ID XPAR_XSPIPS_0_DEVICE_ID

XGpioPs gpio;
XUartPs uart;
XSpiPs Spi;

/* ---------------- LED TASK ---------------- */

void LedTask(void *pvParameters)
{
    while (1)
    {
        XGpioPs_WritePin(&gpio, LED_PIN, 1);
        XUartPs_Send(&uart, (u8*)"LED ON\r\n", 8);

        vTaskDelay(pdMS_TO_TICKS(500));

        XGpioPs_WritePin(&gpio, LED_PIN, 0);
        XUartPs_Send(&uart, (u8*)"LED OFF\r\n", 9);

        vTaskDelay(pdMS_TO_TICKS(500));
    }
}


u8 Ad9361_ReadReg(u16 reg)
{
	u8 tx[3];
	u8 rx[3];

	reg = 0x0000;   // CHIP_ID register

	tx[0] = 0x80 | ((reg >> 8) & 0x3F);  // 0x80 = read
	tx[1] = reg & 0xFF;
	tx[2] = 0x00;

	XSpiPs_PolledTransfer(&Spi, tx, rx, 3);
	printf("RX: %02X %02X %02X\r\n", rx[0], rx[1], rx[2]);

    return rx[2];
}

void Ad9361Task(void *p)
{
	XUartPs_Send(&uart, (u8*)"Start\r\n", strlen("Start\r\n"));
    while (1)
    {
        u8 val = Ad9361_ReadReg(0x037);

        char msg[50];
        sprintf(msg, "AD9361 ID: 0x%02X\r\n", val);

        XUartPs_Send(&uart, (u8*)msg, strlen(msg));

        vTaskDelay(pdMS_TO_TICKS(1000));
    }
}

/* ---------------- MAIN ---------------- */
extern void ps7_init();

int main()
{
	char msg[64];

	//ps7_init();
    XGpioPs_Config *gpio_config;
    XUartPs_Config *uart_config;
    XSpiPs_Config *SpiConfig;

    Xil_ICacheEnable();
    Xil_DCacheEnable();

    /* GPIO init */
    gpio_config = XGpioPs_LookupConfig(XPAR_XGPIOPS_0_DEVICE_ID);
    XGpioPs_CfgInitialize(&gpio, gpio_config, gpio_config->BaseAddr);
    XGpioPs_SetDirectionPin(&gpio, LED_PIN, 1);
    XGpioPs_SetOutputEnablePin(&gpio, LED_PIN, 1);

    /* UART init */
    uart_config = XUartPs_LookupConfig(UART_DEVICE_ID);
    XUartPs_CfgInitialize(&uart, uart_config, uart_config->BaseAddress);
    XUartPs_SetBaudRate(&uart, 115200);

    /* SPI init */
    sprintf(msg, "Before SPI init\r\n");
    XUartPs_Send(&uart, (u8*)msg, strlen(msg));

    SpiConfig = XSpiPs_LookupConfig(SPI_DEVICE_ID);

    sprintf(msg, "After Lookup\r\n");
    XUartPs_Send(&uart, (u8*)msg, strlen(msg));

    XSpiPs_CfgInitialize(&Spi, SpiConfig, SpiConfig->BaseAddress);

    sprintf(msg, "After Init\r\n");
    XUartPs_Send(&uart, (u8*)msg, strlen(msg));

    /* Set as Master, Mode 0 */
    XSpiPs_SetOptions(&Spi,
        XSPIPS_MASTER_OPTION |
        XSPIPS_FORCE_SSELECT_OPTION
    );

    sprintf(msg, "After SetOptions\r\n");
    XUartPs_Send(&uart, (u8*)msg, strlen(msg));

    /* Prescaler (делаем медленный SPI, например ~2-5 MHz) */
    XSpiPs_SetClkPrescaler(&Spi, XSPIPS_CLK_PRESCALE_64);

    sprintf(msg, "After SetPrescaler\r\n");
    XUartPs_Send(&uart, (u8*)msg, strlen(msg));

    /* Выбираем Slave 0 */
    XSpiPs_SetSlaveSelect(&Spi, 0x01);

    sprintf(msg, "After SetSlaveSelect\r\n");
    XUartPs_Send(&uart, (u8*)msg, strlen(msg));

    XUartPs_Send(&uart, (u8*)"FreeRTOS started\r\n", 18);

    /* Создаем задачу */
    xTaskCreate(
        LedTask,
        "LED Task",
        1024,
        NULL,
        1,
        NULL
    );
    xTaskCreate(Ad9361Task, "AD9361_Task", 1024, NULL, tskIDLE_PRIORITY + 1, NULL);
    /* Запуск планировщика */
    vTaskStartScheduler();

    while (1); // сюда никогда не попадем
}
