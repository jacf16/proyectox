# Deploy Local — proyectox

Guía paso a paso para levantar el proyecto en tu máquina con Docker.

---

## Requisitos previos

- **Docker Desktop** (Windows/Mac) o **Docker Engine + Docker Compose** (Linux)
- **Git**
- Puertos libres en tu máquina:
  - `8003` → aplicación Laravel (Nginx)
  - `8004` → Adminer (cliente web tipo phpMyAdmin)
  - `1433` → SQL Server (acceso externo)
- Mínimo **2 GB de RAM disponibles** para el contenedor de SQL Server.

---

## 1. Clonar el repositorio

```bash
git clone <URL_DEL_REPO> proyectox
cd proyectox
```

---

## 2. Configurar el archivo `.env`

Copia el ejemplo:

```bash
cp .env.example .env
```

El archivo ya viene **listo para Docker** con SQL Server. La contraseña por defecto del usuario `sa` es `YourStrong!Passw0rd`. Si la cambias, **debe cumplir la política de SQL Server**: mínimo 8 caracteres con mayúsculas, minúsculas, dígitos y símbolos.

```env
DB_CONNECTION=sqlsrv
DB_HOST=sqlserver
DB_PORT=1433
DB_DATABASE=proyectox
DB_USERNAME=sa
DB_PASSWORD=YourStrong!Passw0rd
DB_ENCRYPT=yes
DB_TRUST_SERVER_CERTIFICATE=true
```

> El mismo `DB_PASSWORD` se inyecta a `MSSQL_SA_PASSWORD` en `docker-compose.yml`, así que con cambiarlo en `.env` basta. `DB_TRUST_SERVER_CERTIFICATE=true` es obligatorio en local porque el contenedor usa un certificado autofirmado y el ODBC Driver 18 rechaza por defecto certificados no confiables.

---

## 3. Construir y levantar los contenedores

```bash
docker compose up -d --build
```

Esto levanta 4 servicios:

| Servicio    | Imagen / Build                              | Puerto host |
|-------------|---------------------------------------------|-------------|
| `app`       | PHP 8.3-FPM (custom, con `sqlsrv`)          | —           |
| `nginx`     | nginx:1.27-alpine                           | `8003`      |
| `sqlserver` | mcr.microsoft.com/mssql/server:2022-latest  | `1433`      |
| `adminer`   | adminer:latest                              | `8004`      |

> **SQL Server 2022 Developer Edition** es **gratis** para desarrollo, pruebas y demos (no para producción). Está activada vía `MSSQL_PID=Developer`.

Verifica que estén corriendo:

```bash
docker compose ps
```

El entrypoint del contenedor `app` se encarga **automáticamente** de:

1. Ejecutar `composer install` si falta `vendor/`.
2. Instalar **Filament PHP** (`composer require filament/filament -W`) si no está en `composer.json`.
3. Esperar a SQL Server y crear la base de datos `proyectox` si no existe.

Sigue el progreso con:

```bash
docker compose logs -f app
```

---

## 4. Generar la clave de la aplicación

```bash
docker compose exec app php artisan key:generate
```

---

## 5. Ejecutar migraciones (y seeders si aplica)

```bash
docker compose exec app php artisan migrate
```

Si tienes seeders:

```bash
docker compose exec app php artisan migrate --seed
```

---

## 6. Instalar el panel de Filament (primera vez)

```bash
docker compose exec app php artisan filament:install --panels
docker compose exec app php artisan make:filament-user
```

El panel quedará accesible en <http://localhost:8003/admin>.

---

## 7. Instalar dependencias de Node y compilar assets

```bash
docker compose exec app npm install
docker compose exec app npm run build
```

Para desarrollo activo con hot reload:

```bash
docker compose exec app npm run dev
```

---

## 8. Permisos de almacenamiento

```bash
docker compose exec app chmod -R 775 storage bootstrap/cache
```

---

## 9. Acceder al proyecto

| Recurso         | URL / Acceso                                                                 |
|-----------------|------------------------------------------------------------------------------|
| Aplicación      | <http://localhost:8003>                                                      |
| Panel Filament  | <http://localhost:8003/admin>                                                |
| Adminer (GUI BD)| <http://localhost:8004> — Sistema: `MS SQL (beta)`, Servidor: `sqlserver`, Usuario: `sa`, Password: `DB_PASSWORD`, Base de datos: `proyectox` |
| SQL Server ext. | `localhost:1433` — usuario `sa` / pass `DB_PASSWORD`                         |

### Clientes desktop alternativos a Adminer

Si prefieres un cliente nativo en lugar de la web:

- **Azure Data Studio** (gratis, oficial de Microsoft)
- **DBeaver Community** (gratis, multiplataforma)
- **SQL Server Management Studio (SSMS)** (gratis, sólo Windows)

Todos se conectan a `localhost,1433` con el usuario `sa`.

---

## Comandos útiles del día a día

```bash
# Ver logs en vivo
docker compose logs -f app
docker compose logs -f nginx
docker compose logs -f sqlserver

# Entrar al contenedor de la app
docker compose exec app bash

# Ejecutar Artisan
docker compose exec app php artisan <comando>

# Cliente sqlcmd dentro del contenedor de SQL Server
docker compose exec sqlserver /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P "$env:DB_PASSWORD" -C -No

# Ejecutar tests
docker compose exec app php artisan test

# Limpiar cache
docker compose exec app php artisan optimize:clear

# Parar los contenedores (los datos persisten)
docker compose stop

# Levantar de nuevo
docker compose start

# Parar y eliminar contenedores (los datos persisten)
docker compose down

# Reconstruir sólo la imagen PHP tras cambios al Dockerfile
docker compose build app
docker compose up -d
```

---

## Persistencia de datos

- La base de datos vive en el volumen Docker `proyectox_sqlserver_data`. **No se pierde** con `down`, `build` ni `restart`.
- El código se monta en vivo: cualquier cambio en archivos `.php`, `.blade.php`, etc. se refleja **inmediatamente** sin rebuild.
- Solo necesitas reconstruir (`docker compose build app`) cuando modifiques `docker/php/Dockerfile`, `docker/php/php.ini` o `docker/php/entrypoint.sh`.

> ⚠️ `docker compose down -v` **borra los volúmenes** y por tanto la base de datos. Úsalo sólo si quieres empezar desde cero.

---

## Solución de problemas

**El puerto 8003 / 8004 / 1433 ya está en uso**
Cambia el mapeo en `docker-compose.yml` (lado izquierdo: `"NUEVO:1433"` por ejemplo) y vuelve a levantar.

**Permisos de `storage/` o `bootstrap/cache/`**

```bash
docker compose exec app chown -R laravel:laravel storage bootstrap/cache
docker compose exec app chmod -R 775 storage bootstrap/cache
```

**`SQLSTATE[08001] ... certificate verify failed: self-signed certificate`**
Asegúrate de tener `DB_TRUST_SERVER_CERTIFICATE=true` en `.env` y que `config/database.php` tenga descomentadas las líneas `'encrypt'` y `'trust_server_certificate'` dentro del bloque `'sqlsrv'`. Luego:

```bash
docker compose exec app php artisan config:clear
```

**`SQLSTATE[08001] ... Login failed for user 'sa'`**
Tu `DB_PASSWORD` no cumple la política de SQL Server (mín. 8 chars con mayúsc/minúsc/dígitos/símbolo) o no coincide con el que se usó al crear el contenedor. Si la cambiaste tras el primer arranque, borra el volumen y vuelve a levantar:

```bash
docker compose down -v
docker compose up -d
```

**SQL Server no arranca / se reinicia en bucle**
Suele ser falta de memoria. SQL Server necesita ~2 GB. Sube el límite de RAM en Docker Desktop → Settings → Resources.

**Resetear la base de datos**

```bash
docker compose exec app php artisan migrate:fresh --seed
```
