@echo off
chcp 65001 > nul
setlocal
cd /d "%~dp0\.."

echo Esta accion borrara todos los pedidos y cambios de la base de datos local para iniciar con una base limpia.
set /p RESP="Confirmar escribiendo SI: "
if /i not "%RESP%"=="SI" (
    echo Operacion cancelada.
    pause
    exit /b 0
)

docker info > nul 2>&1
if errorlevel 1 (
    echo ERROR: Docker Desktop no esta corriendo. Inicia Docker Desktop y vuelve a intentar.
    pause
    exit /b 1
)

call detener.bat no-pause
docker compose down -v
if errorlevel 1 (
    echo ERROR: No se pudo eliminar el volumen de PostgreSQL de Entrega.
    pause
    exit /b 1
)

docker compose up -d
if errorlevel 1 (
    echo ERROR: No se pudo iniciar el contenedor de PostgreSQL. Verifica que el puerto 5432 este libre.
    pause
    exit /b 1
)

echo Esperando a que PostgreSQL cargue los scripts iniciales...
setlocal EnableDelayedExpansion
set /a pg_intentos=0
:esperar_pg
docker exec comedor_uv_entrega_postgres pg_isready -U comedor_user -d comedor_uv > nul 2>&1
if not errorlevel 1 goto pg_listo
set /a pg_intentos+=1
if !pg_intentos! GEQ 25 (
    echo ERROR: PostgreSQL no respondio a tiempo.
    pause
    exit /b 1
)
timeout /t 2 /nobreak > nul
goto esperar_pg

:pg_listo
echo Base de datos reiniciada con datos frescos. Ejecutar iniciar.bat para levantar el sistema.
pause
