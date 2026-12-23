@echo off
rem Protótipo: abre a sala online sem menu. O CRLF é posto por tests/export.sh.
chcp 65001 >nul
cd /d "%~dp0"
set "CODIGO="
set /p "CODIGO=Código da sala (só Enter cria uma sala nova): "
if defined CODIGO (
	start "" tippy-temple.exe -- "--online=%CODIGO%"
	exit /b
)
set "JOGADORES=2"
set /p "JOGADORES=Quantos jogadores, de 2 a 4 (só Enter: 2): "
start "" tippy-temple.exe -- --online "--players=%JOGADORES%"
