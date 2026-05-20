# Build vendor dependencies and application assets for Laravel
FROM composer:2.7 AS vendor
WORKDIR /app

COPY composer.json composer.lock ./
RUN composer install --no-dev --optimize-autoloader --no-scripts --no-progress --prefer-dist

COPY . .
RUN cp .env.example .env
RUN php artisan key:generate --force
RUN php artisan storage:link --force
RUN composer dump-autoload --optimize

# Build frontend assets with Node
FROM node:22-alpine AS node
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
RUN npm run build

# Final runtime image
FROM php:8.2-cli-alpine AS final
WORKDIR /var/www/html
RUN apk add --no-cache zlib-dev libzip-dev oniguruma-dev shadow git bash \
    && docker-php-ext-install pdo pdo_mysql bcmath pcntl zip

COPY --from=vendor /app /var/www/html
COPY --from=node /app/public/build /var/www/html/public/build

EXPOSE 8000
CMD ["php", "artisan", "serve", "--host=0.0.0.0", "--port=8000"]
