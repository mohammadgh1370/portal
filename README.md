# راهنمای اجرا و توسعه پروژه (Docker)

این سند نحوه راه‌اندازی و استفادهٔ محلی از پروژه با Docker (docker compose) را توضیح می‌دهد.

چک‌لیست سریع

- [ ] Docker و Docker Compose (یا Docker CLI v2) نصب شده باشد
- [ ] متغیرهای محیطی در فایل `.env` تنظیم شده باشند (یا از `.env.example` کپی شود)
- [ ] کانتینرها را با `docker compose up -d --build` بالا بیاورید
- [ ] دستورهای composer، artisan و npm را داخل کانتینر `app` اجرا کنید

نکتهٔ مهم: کانتینرها در `docker-compose.yml` از یک متغیر محیطی `CONTAINER_NAME` برای نام کانتینرها استفاده می‌کنند. در این README مثال‌ها از `portal` به عنوان مقدار `CONTAINER_NAME` استفاده شده‌اند، بنابراین نام کانتینرها به صورت `portal_app`, `portal_db`, `portal_nginx`, `portal_redis` خواهند بود. اگر `CONTAINER_NAME` شما متفاوت است، نام‌ها را مطابق آن عوض کنید.

پیش‌نیازها

- Docker (Engine)
- Docker Compose یا Docker CLI v2 (که دستور `docker compose` را پشتیبانی کند)
- حداقل 2-3 گیگابایت فضای آزاد برای دیتابیس و نصب بسته‌ها

راه‌اندازی سریع (Quick start)

1) ساخت یا بررسی فایل محیطی

```bash
# اگر فایل .env ندارید از نمونه کپی کنید
cp .env.example .env || true
```

درون `.env` حداقل مقادیر زیر را بررسی کنید (مقادیر پیش‌فرض compose):

```
DB_CONNECTION=mysql
DB_HOST=db        # وقتی داخل کانتینر app اجرا می‌کنید
DB_PORT=3306      # داخل شبکه داکر
DB_DATABASE=portal
DB_USERNAME=root
DB_PASSWORD=password
```

اگر می‌خواهید از روی میزبان (host) مستقیم به دیتابیس وصل شوید (مثلاً برای ابزارهای DB) می‌توانید از `DB_HOST=127.0.0.1` و `DB_PORT=3313` استفاده کنید (در فایل compose پورت 3313 روی میزبان به 3306 در کانتینر نگاشته شده).

2) بالا آوردن کانتینرها

دستور زیر سرویس‌ها را ساخته و اجرا و بیلد می‌کند (در پس‌زمینه):

```bash
# نسخهٔ modern: docker compose
docker compose up -d --build

# یا اگر از docker-compose قدیمی استفاده می‌کنید:
docker-compose up -d --build
```

3) ورود به کانتینرها

برای باز کردن شل در داخل کانتینر `app` و اجرای دستورات از داخل شبکهٔ داکر:

```bash
docker exec -it portal_app sh
# یا اگر از bash پشتیبانی می‌کند
# docker exec -it portal_app bash

# ورود به کانتینر دیتابیس
docker exec -it portal_db sh

# ورود به کانتینر nginx
docker exec -it portal_nginx sh

# ورود به redis
docker exec -it portal_redis sh
```

اگر مقدار `CONTAINER_NAME` شما متفاوت است (مثلاً `myproject`)، به جای `portal` از آن مقدار استفاده کنید: `docker exec -it ${CONTAINER_NAME}_app sh`.

4) نصب وابستگی‌ها (Composer / NPM)

Composer (داخل کانتینر app):

```bash
# نصب composer packages
docker exec -i portal_app composer install --no-interaction --prefer-dist --optimize-autoloader
```

اگر فایل `composer.json` نیاز به اجرای اسکریپت‌های post-install دارد یا دسترسی نوشتن لازم است، از `-u` یا اجرای دستور داخل شل کانتینر استفاده کنید.

NPM / Vite (در صورت استفاده)

```bash
# نصب npm و بیلد assets (اگر داخل کانتینر node موجود باشد)
docker exec -i portal_app sh -c "npm install && npm run build"
```

5) تولید APP_KEY و اجرای مهاجرت‌ها

```bash
# تولید کلید لاراول
docker exec -i portal_app php artisan key:generate

# اجرای مهاجرت‌ها (مطمئن شوید دیتابیس بالا آمده)
docker exec -i portal_app php artisan migrate --force

# (اختیاری) اجرای seeder
docker exec -i portal_app php artisan db:seed --force
```

توجه: بهتر است این دستورات را از داخل کانتینر `app` اجرا کنید تا از نام سرویس `db` استفاده شود و خطای getaddrinfo رخ ندهد.

6) دسترسی به اپلیکیشن

در فایل `docker-compose.yml` پورت‌های nginx مپ شده‌اند. به طور پیش‌فرض:

- HTTP: پورت میزبان `${HTTP_PORT:-80}` (مثال: http://localhost/)
- HTTPS: `${HTTPS_PORT:-4443}`

اگر نمی‌دانید، پس از بالا آوردن کانتینرها خروجی `docker compose ps` را بررسی کنید.

دستورات مفید و عیب‌یابی

- دیدن وضعیت سرویس‌ها:

```bash
docker compose ps
# یا
docker-compose ps
```

- دیدن لاگ‌های دیتابیس (برای دیباگ خطاهای mysql):

```bash
docker compose logs db --tail=200
```

- ریستارت یک سرویس:

```bash
docker compose restart db
```

- پایین آوردن (خاموش) کامل و حذف volumeها:

```bash
# حذف کانتینرها
docker compose down

# حذف کانتینرها و volumeهای تعریف‌شده در فایل
docker compose down -v
```

- اگر با خطای DNS مثل `getaddrinfo for db failed` مواجه شدید:
  1. مطمئن شوید دستور `php artisan` را داخل کانتینر `app` اجرا می‌کنید، نه روی میزبان.
  2. بررسی کنید سرویس `db` در شبکهٔ داکر بالا آمده (`docker compose ps` و `docker compose logs db`).
  3. بررسی کنید `DB_HOST=db` در `.env` تنظیم شده باشد (برای اجرا از داخل کانتینر). اگر می‌خواهید روی میزبان اجرا کنید از `127.0.0.1:3313` استفاده کنید.

نمونهٔ اجرای migrate با انتظار برای بالا آمدن DB (در صورتی که ابزار netcat موجود باشد):

```bash
# مثال داخل کانتینر app (نیاز به nc یا ابزار معادل دارد)
docker exec -i portal_app sh -c "until nc -z db 3306; do sleep 1; done; php artisan migrate --force"
```

تست‌ها و توسعه

- اجرای تست‌های PHPUnit/پک‌های تست لاراول:

```bash
# اجرای تست‌ها از داخل کانتینر
docker exec -it portal_app vendor/bin/phpunit
# یا
docker exec -it portal_app php artisan test
```

سوالات متداول (FAQ)

Q: چرا وقتی روی میزبان `php artisan migrate` را اجرا می‌کنم خطای `php_network_getaddresses: getaddrinfo for db failed` می‌گیرم؟
A: چون hostname `db` فقط داخل شبکهٔ Docker قابل حل است؛ روی میزبان باید از `127.0.0.1:3313` استفاده کنید یا دستور را داخل کانتینر اجرا کنید.

Q: پورت دیتابیس روی میزبان چیست؟
A: در این پروژه پورت 3313 روی میزبان به 3306 داخل کانتینر نگاشته شده است؛ بنابراین از host:127.0.0.1:3313 می‌توانید به mysql وصل شوید.

Q: نام کانتینرها دقیقا چیست؟
A: در فایل `docker-compose.yml` از متغیر محیطی `CONTAINER_NAME` استفاده شده؛ در مثال ما مقدارش `portal` است و کانتینرها `portal_app`, `portal_db`, `portal_nginx`, `portal_redis` خواهند بود.

پایان

اگر مایل باشید من می‌تونم موارد زیر رو هم اضافه کنم یا اتوماسیون انجام بدم:
- اسکریپت‌های shell برای اجرای گام‌های راه‌اندازی (install, migrate, seed)
- اضافه کردن یک `Makefile` با هدف‌های `make up`, `make down`, `make migrate`
- دستورالعمل‌های اضافی برای CI/CD
