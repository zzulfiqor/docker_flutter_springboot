# Design Doc: Dockerized Flutter Web + Spring Boot + PostgreSQL (Product CRUD)

**Date:** 2026-03-18
**Status:** Approved

---

## Overview

Contoh project monorepo yang mendemonstrasikan setup Dockerized untuk Flutter Web (frontend), Spring Boot (backend), dan PostgreSQL (database) dalam satu `docker compose up --build`. Tujuan utama: onboarding tim baru atau pindah device cukup satu command tanpa drama environment mismatch.

Fitur yang di-demo: **CRUD Product** (id, name, price, stock).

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
│   ├── pom.xml
│   └── Dockerfile             # Multi-stage: Maven build → JRE Alpine run
├── docker-compose.yml
└── .env
```

---

## Architecture

3 service yang diatur oleh Docker Compose:

| Service | Image | Port |
|---------|-------|------|
| `db` | postgres:15-alpine | internal only |
| `backend` | eclipse-temurin:21 → JRE Alpine | 8080:8080 |
| `frontend` | Flutter SDK → node:18-alpine | 3000:3000 |

**Urutan start:**
1. `db` start + healthcheck (`pg_isready`)
2. `backend` start setelah `db` healthy (`depends_on` + `condition: service_healthy`)
3. `frontend` start independen (tidak perlu tunggu backend)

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

Spring Boot menggunakan JPA/Hibernate dengan `spring.jpa.hibernate.ddl-auto=update` untuk auto-create table.

---

## REST API (Spring Boot)

Base URL: `http://localhost:8080`

| Method | Endpoint | Deskripsi |
|--------|----------|-----------|
| GET | `/api/products` | List semua product |
| POST | `/api/products` | Tambah product baru |
| PUT | `/api/products/{id}` | Update product |
| DELETE | `/api/products/{id}` | Hapus product |

**CORS:** Allow origin `http://localhost:3000`.

---

## Flutter Web UI

- Tabel list semua product
- FAB / tombol untuk tambah product (dialog form)
- Tombol edit & delete per row
- Package: `http` untuk REST calls
- API base URL: `http://localhost:8080` (dari browser; di Docker network backend diakses via `http://backend:8080` untuk server-side, tapi Flutter Web berjalan di browser sehingga tetap hit `localhost:8080`)

---

## Dockerfile Strategy

### Frontend (Multi-stage)
```
Stage 1: google/dart atau flutter image → flutter build web
Stage 2: node:18-alpine → npm install -g serve → serve build/web
```

### Backend (Multi-stage)
```
Stage 1: eclipse-temurin:21 + Maven → mvn package
Stage 2: eclipse-temurin:21-jre-alpine → java -jar app.jar
```

---

## Environment Variables (.env)

```env
POSTGRES_DB=product_db
POSTGRES_USER=admin
POSTGRES_PASSWORD=secret123
SPRING_DATASOURCE_URL=jdbc:postgresql://db:5432/product_db
SPRING_DATASOURCE_USERNAME=admin
SPRING_DATASOURCE_PASSWORD=secret123
```

Tidak ada credential yang hardcode di `docker-compose.yml`.

---

## docker-compose.yml Key Points

- `db` service: healthcheck dengan `pg_isready -U ${POSTGRES_USER}`
- `backend` service: `depends_on: db: condition: service_healthy`
- Semua env var dibaca dari `.env` file
- DB port tidak di-expose ke host (hanya Docker internal network)

---

## Success Criteria

- `docker compose up --build` berhasil start semua 3 service
- Flutter Web di `http://localhost:3000` bisa list, tambah, edit, hapus product
- Data tersimpan di PostgreSQL dan persisten selama container hidup
- Tidak ada credential hardcode di source code
