@echo off
setlocal EnableDelayedExpansion
chcp 65001 > nul

cd D:\vitis_workspace\pluto_adi_proj\Debug

arm-none-eabi-objcopy -O binary pluto_adi_proj.elf pluto_adi.bin

REM ================================
REM НАСТРОЙКИ
REM ================================

REM firmware.dfu начинается здесь во flash
set FLASH_BASE=2097152

REM Смещение начала приложения от начала firmware (в байтах)
set APP_OFFSET=3145728

REM RAM адрес для загрузки
set RAM_ADDR=16777216

REM Имена файлов
set BITSTREAM=bitstream_adi.bin
set APP=pluto_adi.bin
set PAD=pad.bin
set OUTPUT=combined.bin

REM ================================
REM ПРОВЕРКА ФАЙЛОВ
REM ================================

if not exist %BITSTREAM% (
    echo ERROR: %BITSTREAM% not found
    exit /b 1
)

if not exist %APP% (
    echo ERROR: %APP% not found
    exit /b 1
)

REM ================================
REM РАЗМЕР BITSTREAM
REM ================================

for %%A in (%BITSTREAM%) do set BIT_SIZE=%%~zA
for %%A in (%APP%) do set APP_SIZE=%%~zA

echo Bitstream size: %BIT_SIZE% bytes
echo App size: %APP_SIZE% bytes

REM ================================
REM PADDING
REM ================================

set /a PAD_SIZE=%APP_OFFSET% - %BIT_SIZE%

if %PAD_SIZE% LSS 0 (
    echo ERROR: Bitstream is larger than APP_OFFSET
    exit /b 1
)

echo Padding size: %PAD_SIZE% bytes

if exist %PAD% del %PAD%
fsutil file createnew %PAD% %PAD_SIZE%

REM ================================
REM СКЛЕИВАНИЕ
REM ================================

if exist %OUTPUT% del %OUTPUT%
copy /b %BITSTREAM% + %PAD% + %APP% %OUTPUT%

for %%A in (%OUTPUT%) do set OUT_SIZE=%%~zA
echo Combined size: %OUT_SIZE% bytes

REM ================================
REM ВЫЧИСЛЕНИЕ FLASH АДРЕСОВ
REM ================================

set /a BIT_FLASH=%FLASH_BASE%
set /a APP_FLASH=%FLASH_BASE% + %APP_OFFSET%

REM ================================
REM КОНВЕРТАЦИЯ В HEX
REM ================================

for /f %%A in ('powershell -command "('{0:X}' -f %BIT_SIZE%)"') do set BIT_SIZE_HEX=0x%%A
for /f %%A in ('powershell -command "('{0:X}' -f %APP_SIZE%)"') do set APP_SIZE_HEX=0x%%A
for /f %%A in ('powershell -command "('{0:X}' -f %BIT_FLASH%)"') do set BIT_FLASH_HEX=0x%%A
for /f %%A in ('powershell -command "('{0:X}' -f %APP_FLASH%)"') do set APP_FLASH_HEX=0x%%A
for /f %%A in ('powershell -command "('{0:X}' -f %RAM_ADDR%)"') do set RAM_ADDR_HEX=0x%%A

REM ================================
REM ВЫВОД КОМАНД ДЛЯ MICROBOOT
REM ================================

echo.
echo ============================================
echo  COPY THIS INTO MICROBOOT:
echo ============================================
echo.
echo sf probe 0
echo sf read %RAM_ADDR_HEX% %BIT_FLASH_HEX% %BIT_SIZE_HEX%
echo fpga load 0 %RAM_ADDR_HEX% %BIT_SIZE_HEX%
echo sf read %RAM_ADDR_HEX% %APP_FLASH_HEX% %APP_SIZE_HEX%
echo go %RAM_ADDR_HEX%
echo.
echo ============================================

pause