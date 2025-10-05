@echo off

for /f "usebackq delims=" %%P in (`where /r "C:\Windows\System32" powershell.exe`) do set "powershellexe=%%P"

echo %powershellexe% -NoExit -ExecutionPolicy Bypass -Command ". '%CD:~0,-4%srv\StartServer.ps1'" > link.txt