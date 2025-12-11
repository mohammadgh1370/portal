# Build stage for installing dependencies and building PHP extensions
FROM php:8.4-fpm-alpine AS build-stage

WORKDIR /var/www

# Install build dependencies, build extensions, and Composer
RUN apk update && apk add --no-cache \
    build-base \
    curl \
    git \
    oniguruma-dev \
    libzip-dev \
    && docker-php-ext-install mbstring zip exif pcntl pdo_mysql \
    && curl -sS https://getcomposer.org/installer | php -- --install-dir=/usr/local/bin --filename=composer

# Final stage with a minimal image
FROM php:8.4-fpm-alpine

WORKDIR /var/www

# Install runtime dependencies for zip and other extensions
RUN apk update && apk add --no-cache \
    libzip git curl

# Copy PHP extensions and Composer from the build stage
COPY --from=build-stage /usr/local/lib/php/extensions /usr/local/lib/php/extensions
COPY --from=build-stage /usr/local/bin/composer /usr/local/bin/composer
COPY --from=build-stage /usr/local/etc/php /usr/local/etc/php

# Create the necessary directory for Composer
RUN mkdir -p /.composer
RUN chmod -R 777 /.composer

# Set command
CMD ["php-fpm"]
