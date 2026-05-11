#!/bin/bash
set -e

cd /var/www

# 1) composer install si no existe vendor/
if [ ! -f "vendor/autoload.php" ]; then
    echo "==> Running composer install..."
    composer install --no-interaction --prefer-dist --optimize-autoloader
fi

# 2) Instala Filament PHP (última versión estable) si no está aún
if [ "${INSTALL_FILAMENT:-true}" = "true" ] && ! grep -q '"filament/filament"' composer.json; then
    echo "==> Installing Filament PHP (latest)..."
    composer require filament/filament -W --no-interaction
fi

# 3) Espera SQL Server y crea la BD si no existe
if [ -n "${DB_HOST}" ] && [ -n "${DB_PASSWORD}" ] && [ -n "${DB_DATABASE}" ]; then
    echo "==> Waiting for SQL Server at ${DB_HOST}..."
    for i in $(seq 1 30); do
        if /opt/mssql-tools18/bin/sqlcmd -S "${DB_HOST}" -U "${DB_USERNAME:-sa}" -P "${DB_PASSWORD}" -C -No -Q "SELECT 1" > /dev/null 2>&1; then
            echo "==> SQL Server is up."
            /opt/mssql-tools18/bin/sqlcmd -S "${DB_HOST}" -U "${DB_USERNAME:-sa}" -P "${DB_PASSWORD}" -C -No \
                -Q "IF DB_ID('${DB_DATABASE}') IS NULL CREATE DATABASE [${DB_DATABASE}]" || true
            break
        fi
        sleep 2
    done
fi

exec "$@"
