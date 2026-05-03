# Deploy Local — proyectox

Guía paso a paso para levantar el proyecto en tu máquina con Docker.

---

## Requisitos previos

- **Docker Desktop** (Windows/Mac) o **Docker Engine + Docker Compose** (Linux)
- **Git**
- Puertos libres en tu máquina:
  - `8003` → aplicación Laravel (Nginx)
  - `8004` → phpMyAdmin
  - `3307` → MySQL (acceso externo)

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

El archivo ya viene **listo para Docker**. Lo único que **debes cambiar** son las contraseñas de la base de datos:

```env
DB_PASSWORD=<TU_PASSWORD_AQUI>
DB_ROOT_PASSWORD=<TU_ROOT_PASSWORD_AQUI>
```

> Estas mismas variables son leídas por `docker-compose.yml` para crear el usuario MySQL al inicializar el contenedor, así que con cambiarlas en `.env` basta — no toques `docker-compose.yml`.

---

## 3. Construir y levantar los contenedores

```bash
docker compose up -d --build
```

Esto levanta 4 servicios:

| Servicio       | Imagen / Build         | Puerto host |
|----------------|------------------------|-------------|
| `app`          | PHP 8.3-FPM (custom)   | —           |
| `nginx`        | nginx:1.27-alpine      | `8003`      |
| `mysql`        | mysql:8.0              | `3307`      |
| `phpmyadmin`   | phpmyadmin:5-apache    | `8004`      |

Verifica que estén corriendo:

```bash
docker compose ps
```

---

## 4. Instalar dependencias de PHP

```bash
docker compose exec app composer install
```

---

## 5. Generar la clave de la aplicación

```bash
docker compose exec app php artisan key:generate
```

---

## 6. Ejecutar migraciones (y seeders si aplica)

```bash
docker compose exec app php artisan migrate
```

Si tienes seeders:

```bash
docker compose exec app php artisan migrate --seed
```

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

| Recurso       | URL / Acceso                                                          |
|---------------|-----------------------------------------------------------------------|
| Aplicación    | <http://localhost:8003>                                               |
| phpMyAdmin    | <http://localhost:8004> — usuario `root` / pass `DB_ROOT_PASSWORD`    |
| MySQL externo | `localhost:3307` — usuario `laravel` / pass `DB_PASSWORD`             |

---

## Comandos útiles del día a día

```bash
# Ver logs en vivo
docker compose logs -f app
docker compose logs -f nginx

# Entrar al contenedor de la app
docker compose exec app bash

# Ejecutar Artisan
docker compose exec app php artisan <comando>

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

- La base de datos vive en el volumen Docker `proyectox_mysql_data`. **No se pierde** con `down`, `build` ni `restart`.
- El código se monta en vivo: cualquier cambio en archivos `.php`, `.blade.php`, etc. se refleja **inmediatamente** sin rebuild.
- Solo necesitas reconstruir (`docker compose build app`) cuando modifiques `docker/php/Dockerfile` o `docker/php/php.ini`.

> ⚠️ `docker compose down -v` **borra los volúmenes** y por tanto la base de datos. Úsalo sólo si quieres empezar desde cero.

---

## Solución de problemas

**El puerto 8003/8004/3307 ya está en uso**
Cambia el mapeo en `docker-compose.yml` (lado izquierdo: `"NUEVO:80"`) y vuelve a levantar.

**Permisos de `storage/` o `bootstrap/cache/`**

```bash
docker compose exec app chown -R laravel:laravel storage bootstrap/cache
docker compose exec app chmod -R 775 storage bootstrap/cache
```

**`SQLSTATE[HY000] [2002] Connection refused`**
Verifica que `DB_HOST=mysql` en `.env` (no `127.0.0.1`) y que el contenedor `proyectox_mysql` esté `Up`.

**Resetear la base de datos**

```bash
docker compose exec app php artisan migrate:fresh --seed
```
