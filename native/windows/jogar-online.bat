@echo off
rem Protótipo: abre a sala online sem menu. O CRLF é posto por tests/export.sh.
chcp 65001 >nul
cd /d "%~dp0"
set "ACEITE="
set /p "ACEITE=Você leu e aceita a LICENCA.txt? (S para aceitar): "
if defined ACEITE set "ACEITE=%ACEITE: =%"
if /i "%ACEITE%"=="S" goto aceito
if /i "%ACEITE%"=="SIM" goto aceito
echo O jogo não foi aberto.
pause
exit /b 1
:aceito
set "CODIGO="
set /p "CODIGO=Código da sala (só Enter cria uma sala nova): "
if defined CODIGO set "CODIGO=%CODIGO: =%"
if defined CODIGO (
	start "" tippy-temple.exe -- "--online=%CODIGO%"
	exit /b
)
set "JOGADORES=2"
set /p "JOGADORES=Quantos jogadores, de 2 a 4 (só Enter: 2): "
start "" tippy-temple.exe -- --online "--players=%JOGADORES%"
