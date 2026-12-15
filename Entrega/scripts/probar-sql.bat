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
if not errorlevel 1 goto ejecutar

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
if not errorlevel 1 goto ejecutar
set /a pg_intentos+=1
if !pg_intentos! GEQ 25 (
    echo ERROR: PostgreSQL no respondio a tiempo.
    pause
    exit /b 1
)
timeout /t 2 /nobreak > nul
goto esperar_pg

:ejecutar
echo ==================================================
echo   Ejecutando consultas Q01-Q12 (solo lectura)
echo ==================================================
docker exec -i comedor_uv_entrega_postgres psql -U comedor_user -d comedor_uv -v ON_ERROR_STOP=1 < "db\03_consultas.sql"
if errorlevel 1 (
    echo ERROR: Fallo la ejecucion de db\03_consultas.sql.
    pause
    exit /b 1
)

echo.
echo ==================================================
echo   Probando funciones definidas por el usuario
echo ==================================================
docker exec -i comedor_uv_entrega_postgres psql -U comedor_user -d comedor_uv -v ON_ERROR_STOP=1 -c "SELECT fn_siguiente_referencia_diaria(CURRENT_DATE) AS siguiente_ref_hoy, fn_siguiente_referencia_diaria(CURRENT_DATE + 1) AS siguiente_ref_manana;"
if errorlevel 1 (
    pause
    exit /b 1
)

docker exec -i comedor_uv_entrega_postgres psql -U comedor_user -d comedor_uv -v ON_ERROR_STOP=1 -c "SELECT fn_total_gastado_estudiante((SELECT id FROM usuarios WHERE credencial_institucional = 'S24010006')) AS total_gastado_s24010006;"
if errorlevel 1 (
    pause
    exit /b 1
)

docker exec -i comedor_uv_entrega_postgres psql -U comedor_user -d comedor_uv -v ON_ERROR_STOP=1 -c "SELECT u.credencial_institucional, u.nivel_restriccion, f.permitido, f.motivo FROM usuarios u CROSS JOIN LATERAL fn_puede_ordenar_estudiante(u.id, 'mostrador') f WHERE u.credencial_institucional IN ('S24010001', 'S24010004', 'S24010005', 'S24010006') ORDER BY u.credencial_institucional;"
if errorlevel 1 (
    pause
    exit /b 1
)

echo.
echo Pruebas SQL de solo lectura completadas sin errores.
pause
