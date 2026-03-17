# Design Doc: Dockerized Flutter Web + Spring Boot + PostgreSQL (Product CRUD)

**Date:** 2026-03-18
**Status:** Approved

---

## Overview

Contoh project monorepo yang mendemonstrasikan setup Dockerized untuk Flutter Web (frontend), Spring Boot (backend), dan PostgreSQL (database) dalam satu `docker compose up --build`. Tujuan utama: onboarding tim baru atau pindah device cukup satu command tanpa drama environment mismatch.

Fitur yang di-demo: **CRUD Product** (id, name, price, stock).

> **Note:** Project ini adalah demo/onboarding template. Credential default (`secret123`) dan konfigurasi DDL (`update`) hanya cocok untuk lokal. Wajib diganti sebelum digunakan di lingkungan production.

---

## Struktur Project

```
docker_flutter_springboot/
├── frontend/
│   ├── lib/
│   │   └── main.dart          # CRUD UI Product
│   ├── pubspec.yaml
│   └── Dockerfile             # Multi-stage: Flutter build → Node.js serve
├── backend/
│   ├── src/main/java/com/example/product/
│   │   ├── ProductController.java
│   │   ├── ProductService.java
│   │   ├── ProductRepository.java
│   │   └── Product.java
│   ├── src/main/resources/
│   │   └── application.properties
│   ├── pom.xml
│   └── Dockerfile             # Multi-stage: Maven build → JRE Alpine run
├── docker-compose.yml
├── .env                       # Credentials (wajib masuk .gitignore)
└── .env.example               # Template kosong untuk onboarding
```

---

## Architecture

3 service dalam satu shared Docker network (`app-network`):

| Service | Image | Port |
|---------|-------|------|
| `db` | postgres:15-alpine | internal only |
| `backend` | maven:3.9-eclipse-temurin-21 → eclipse-temurin:21-jre-alpine | 8080:8080 |
| `frontend` | ghcr.io/cirruslabs/flutter:stable → node:18-alpine | 3000:3000 |

> **Note:** `ghcr.io/cirruslabs/flutter` adalah image komunitas (tidak ada image resmi Flutter dari Google). Pin ke tag spesifik (misal `ghcr.io/cirruslabs/flutter:3.19.0`) untuk reproducible builds.

**Urutan start:**
1. `db` — healthcheck: `pg_isready -U ${POSTGRES_USER} -d ${POSTGRES_DB}`
2. `backend` — start setelah `db` healthy; healthcheck: `wget -qO- http://localhost:8080/actuator/health`
3. `frontend` — start setelah `backend` healthy; healthcheck: `wget -qO- http://localhost:3000`

> `wget` digunakan (bukan `curl`) karena alpine images tidak include `curl` secara default.

**Data persistence:** Named volume `pgdata:/var/lib/postgresql/data`. Data tetap ada setelah `docker compose down`. Data hilang hanya jika `docker compose down -v`.

---

## Entity & Database

```sql
CREATE TABLE product (
  id    BIGSERIAL PRIMARY KEY,
  name  VARCHAR(255) NOT NULL,
  price DECIMAL(10,2) NOT NULL,
  stock INTEGER NOT NULL
);
```

Schema dikelola oleh Hibernate via `spring.jpa.hibernate.ddl-auto=update` (dikonfigurasi di `application.properties`).

> Untuk production: gunakan `validate` + Flyway atau Liquibase.

---

## REST API (Spring Boot)

Base URL: `http://localhost:8080`

| Method | Endpoint | Success | Error | Deskripsi |
|--------|----------|---------|-------|-----------|
| GET | `/api/products` | 200 + `[]` | — | List semua product |
| GET | `/api/products/{id}` | 200 + object | 404 jika tidak ada | Ambil satu product |
| POST | `/api/products` | 201 + object | 400 jika invalid | Tambah product |
| PUT | `/api/products/{id}` | 200 + object | 400 invalid, 404 tidak ada | Update product |
| DELETE | `/api/products/{id}` | 204 | 404 jika tidak ada | Hapus product |

Request body POST/PUT harus `Content-Type: application/json`.

**CORS:** Dikonfigurasi via `WebMvcConfigurer` bean. Allowed origin dibaca dari property `app.cors.allowed-origins` yang di-map di `application.properties` dengan `@Value("${app.cors.allowed-origins}")`. Value-nya di-inject via env var `APP_CORS_ALLOWED_ORIGINS`.

**Input Validation:** `@Valid` + `@NotBlank` (name), `@DecimalMin("0.0")` (price), `@Min(0)` (stock) → HTTP 400 jika gagal.

**Spring Boot Actuator:** `management.endpoints.web.exposure.include=health` — hanya `/actuator/health` yang di-expose.

---

## Flutter Web UI

- Tabel list semua product
- FAB untuk tambah product (buka dialog form)
- Tombol edit per row (pre-fill form via `GET /api/products/{id}`)
- Tombol delete per row dengan konfirmasi dialog
- **Loading state:** FAB dan tombol disabled + progress indicator saat API call in-flight
- **Error handling:** Setiap API error (400, 404, 500, network error) ditampilkan via `SnackBar`
- Package: `http` untuk REST calls
- API base URL: `http://localhost:8080` dikonfigurasi via `--dart-define=API_BASE_URL=http://localhost:8080` saat build, agar mudah diganti untuk non-localhost deployment

---

## Dockerfile Strategy

### Frontend (Multi-stage)
```
Stage 1: ghcr.io/cirruslabs/flutter:3.19.0
         WORKDIR /app
         COPY . .
         RUN flutter build web --release --dart-define=API_BASE_URL=http://localhost:8080

Stage 2: node:18-alpine
         WORKDIR /app
         RUN npm install -g serve@14
         COPY --from=stage1 /app/build/web ./build/web
         CMD ["serve", "-s", "build/web", "-l", "3000"]
```
- `COPY --from=stage1` mengambil artifact dari Stage 1
- `serve@14` dipin untuk build deterministic
- Flag `-s` wajib agar SPA routing Flutter Web berfungsi (fallback ke `index.html`)

### Backend (Multi-stage)
```
Stage 1: maven:3.9-eclipse-temurin-21
         WORKDIR /app
         COPY . .
         RUN mvn package -DskipTests

Stage 2: eclipse-temurin:21-jre-alpine
         WORKDIR /app
         COPY --from=stage1 /app/target/*.jar app.jar
         ENTRYPOINT ["java", "-jar", "app.jar"]
```
- Stage 1: `maven:3.9-eclipse-temurin-21` sudah include Maven + JDK
- Stage 2: hanya JRE (image lebih kecil)

---

## application.properties (Backend)

```properties
spring.datasource.url=${SPRING_DATASOURCE_URL}
spring.datasource.username=${SPRING_DATASOURCE_USERNAME}
spring.datasource.password=${SPRING_DATASOURCE_PASSWORD}
spring.jpa.hibernate.ddl-auto=update
spring.jpa.show-sql=false
management.endpoints.web.exposure.include=health
app.cors.allowed-origins=${APP_CORS_ALLOWED_ORIGINS}
```

Semua nilai sensitif di-inject via environment variable dari `.env`.

---

## Environment Variables (.env)

```env
POSTGRES_DB=product_db
POSTGRES_USER=admin
POSTGRES_PASSWORD=secret123
SPRING_DATASOURCE_URL=jdbc:postgresql://db:5432/product_db
SPRING_DATASOURCE_USERNAME=admin
SPRING_DATASOURCE_PASSWORD=secret123
APP_CORS_ALLOWED_ORIGINS=http://localhost:3000
```

> **Penting:** Nilai di atas adalah demo-only. Ganti semua credential sebelum digunakan di lingkungan nyata. `.env` wajib masuk `.gitignore`. Sertakan `.env.example` dengan nilai kosong untuk onboarding.

---

## docker-compose.yml

```yaml
services:
  db:
    image: postgres:15-alpine
    env_file: .env
    healthcheck:
      test: ["CMD", "pg_isready", "-U", "${POSTGRES_USER}", "-d", "${POSTGRES_DB}"]
      interval: 10s
      timeout: 5s
      retries: 5
      start_period: 30s
    volumes:
      - pgdata:/var/lib/postgresql/data
    networks: [app-network]

  backend:
    build: ./backend
    env_file: .env
    depends_on:
      db:
        condition: service_healthy
    healthcheck:
      test: ["CMD", "wget", "-qO-", "http://localhost:8080/actuator/health"]
      interval: 10s
      timeout: 5s
      retries: 10
      start_period: 45s
    ports: ["8080:8080"]
    networks: [app-network]

  frontend:
    build: ./frontend
    depends_on:
      backend:
        condition: service_healthy
    healthcheck:
      test: ["CMD", "wget", "-qO-", "http://localhost:3000"]
      interval: 10s
      timeout: 5s
      retries: 5
      start_period: 10s
    ports: ["3000:3000"]
    networks: [app-network]

volumes:
  pgdata:

networks:
  app-network:
    driver: bridge
```

---

## Security Notes

- Tidak ada credential hardcode di source code atau `docker-compose.yml`
- `.env` di `.gitignore`, `.env.example` disertakan
- DB port tidak di-expose ke host
- Actuator hanya expose `/health`
- Credential default (`secret123`) adalah demo-only — wajib diganti untuk penggunaan nyata

---

## Success Criteria

- `docker compose up --build` selesai tanpa error; semua 3 container mencapai status `healthy`
- `GET http://localhost:8080/actuator/health` → HTTP 200, body `{"status":"UP"}`
- `GET http://localhost:8080/api/products` → HTTP 200, body array JSON
- Flutter Web di `http://localhost:3000` dapat diakses tanpa CORS error di browser console
- `POST /api/products` dengan data valid → HTTP 201, data muncul di tabel
- `PUT /api/products/{id}` dengan data valid → HTTP 200, data terupdate
- `DELETE /api/products/{id}` → HTTP 204, row hilang dari tabel
- `GET /api/products/{id}` dengan id tidak ada → HTTP 404
- `POST /api/products` dengan name kosong → HTTP 400
- API error di Flutter UI tampil via SnackBar, tidak crash
- `docker compose down && docker compose up` → data product tetap ada (volume persisten)
