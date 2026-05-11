FROM php:8.3-fpm

ARG USER_ID=1000
ARG GROUP_ID=1000
ARG NODE_MAJOR=20

# --- OS dependencies ---
RUN apt-get update && apt-get install -y --no-install-recommends \
        git \
        curl \
        ca-certificates \
        gnupg \
        apt-transport-https \
        lsb-release \
        zip \
        unzip \
        libpng-dev \
        libjpeg-dev \
        libfreetype6-dev \
        libwebp-dev \
        libonig-dev \
        libxml2-dev \
        libxslt1-dev \
        libzip-dev \
        libicu-dev \
        libmagickwand-dev \
    && rm -rf /var/lib/apt/lists/*

# --- Microsoft ODBC Driver 18 + mssql-tools18 (para sqlsrv / pdo_sqlsrv) ---
RUN curl -fsSL https://packages.microsoft.com/keys/microsoft.asc \
        | gpg --dearmor -o /usr/share/keyrings/microsoft-prod.gpg \
    && echo "deb [signed-by=/usr/share/keyrings/microsoft-prod.gpg] https://packages.microsoft.com/debian/12/prod bookworm main" \
        > /etc/apt/sources.list.d/mssql-release.list \
    && apt-get update \
    && ACCEPT_EULA=Y apt-get install -y --no-install-recommends \
        msodbcsql18 \
        mssql-tools18 \
        unixodbc-dev \
    && rm -rf /var/lib/apt/lists/*

ENV PATH="${PATH}:/opt/mssql-tools18/bin"

# --- PHP extensions ---
RUN docker-php-ext-configure gd --with-freetype --with-jpeg --with-webp \
    && docker-php-ext-install -j"$(nproc)" \
        mbstring \
        exif \
        pcntl \
        bcmath \
        gd \
        zip \
        intl \
        opcache \
        xsl \
        soap \
    && pecl install redis imagick sqlsrv pdo_sqlsrv \
    && docker-php-ext-enable redis imagick sqlsrv pdo_sqlsrv

# --- Node.js ---
RUN curl -fsSL https://deb.nodesource.com/setup_${NODE_MAJOR}.x | bash - \
    && apt-get install -y --no-install-recommends nodejs \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# --- Composer ---
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

# --- Usuario laravel ---
RUN groupadd -g ${GROUP_ID} laravel || true \
    && useradd -u ${USER_ID} -g ${GROUP_ID} -m -s /bin/bash laravel || true

WORKDIR /var/www

RUN chown -R laravel:laravel /var/www

# --- Entrypoint que corre composer install + filament ---
COPY docker/php/entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

USER laravel

EXPOSE 9000
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["php-fpm"]
