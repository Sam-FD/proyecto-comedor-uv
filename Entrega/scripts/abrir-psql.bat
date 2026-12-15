@echo off
chcp 65001 > nul
setlocal EnableDelayedExpansion
cd /d "%~dp0\.."

docker info > nul 2>&1
if errorlevel 1 (
    echo ERROR: Docker Desktop no esta corriendo.
    pause
    exit /b 1
)

docker exec comedor_uv_entrega_postgres pg_isready -U comedor_user -d comedor_uv > nul 2>&1
if not errorlevel 1 goto abrir

echo Iniciando contenedor PostgreSQL de Entrega...
docker compose up -d
if errorlevel 1 (
    echo ERROR: No se pudo iniciar comedor_uv_entrega_postgres. Verifica el puerto 5432.
    pause
    exit /b 1
)

set /a pg_intentos=0
:esperar_pg
docker exec comedor_uv_entrega_postgres pg_isready -U comedor_user -d comedor_uv > nul 2>&1
if not errorlevel 1 goto abrir
set /a pg_intentos+=1
if !pg_intentos! GEQ 25 (
    echo ERROR: PostgreSQL no respondio a tiempo.
    pause
    exit /b 1
)
timeout /t 2 /nobreak > nul
goto esperar_pg

:abrir
echo Conectando a PostgreSQL (comedor_uv_entrega_postgres)...
echo Escribe \q para salir de psql.
echo.
docker exec -it comedor_uv_entrega_postgres psql -U comedor_user -d comedor_uv
