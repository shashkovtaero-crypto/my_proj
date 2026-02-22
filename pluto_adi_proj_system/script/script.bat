@echo off
setlocal EnableDelayedExpansion

arm-none-eabi-objcopy -O binary ${PWD}\pluto_adi_proj.elf ${PWD}\pluto_adi.bin

REM ================================
REM НАСТРОЙКИ
REM ================================

REM Смещение начала приложения (в байтах от начала firmware)
set APP_OFFSET=3145728

REM Имена файлов
set BITSTREAM=bitstream_adi.bin
set APP=pluto_adi.bin
set PAD=pad.bin
set OUTPUT=combined.bin

REM ================================
REM ПРОВЕРКА ФАЙЛОВ
REM ================================
cd ${PWD}
if not exist %BITSTREAM% (
    echo ERROR: %BITSTREAM% not found
    exit /b 1
)

if not exist %APP% (
    echo ERROR: %APP% not found
    exit /b 1
)

REM ================================
REM ПОЛУЧЕНИЕ РАЗМЕРА BITSTREAM
REM ================================

for %%A in (%BITSTREAM%) do set BIT_SIZE=%%~zA

echo Bitstream size: %BIT_SIZE% bytes
echo App must start at offset: %APP_OFFSET% bytes

REM ================================
REM ВЫЧИСЛЕНИЕ PADDING
REM ================================

set /a PAD_SIZE=%APP_OFFSET% - %BIT_SIZE%

if %PAD_SIZE% LSS 0 (
    echo ERROR: Bitstream is larger than APP_OFFSET
    exit /b 1
)

echo Padding size: %PAD_SIZE% bytes

REM ================================
REM СОЗДАНИЕ PAD ФАЙЛА
REM ================================

if exist %PAD% del %PAD%

fsutil file createnew %PAD% %PAD_SIZE%

REM ================================
REM СКЛЕИВАНИЕ
REM ================================

if exist %OUTPUT% del %OUTPUT%

copy /b %BITSTREAM% + %PAD% + %APP% %OUTPUT%

echo.
echo Combined file created: %OUTPUT%

REM ================================
REM ПРОВЕРКА РАЗМЕРА
REM ================================

for %%A in (%OUTPUT%) do set OUT_SIZE=%%~zA

echo Combined size: %OUT_SIZE% bytes

echo Done.
pause