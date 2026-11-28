@echo off
rem Builds MARIO.COM from the sources in src\
nasm -f bin -i src\ src\mario.asm -o MARIO.COM
if errorlevel 1 goto failed
echo MARIO.COM built.
goto end
:failed
echo Build failed.
:end
