# Dockerized Flutter Web + Spring Boot + PostgreSQL

Demo CRUD produk dengan Flutter Web, REST API Spring Boot, dan PostgreSQL. Docker Compose menjalankan frontend, backend, dan database untuk pengembangan lokal.

## Demo

![Demo API Product CRUD: create, read, update, delete, lalu verifikasi daftar kosong](docs/product-crud-api.gif)

Animasi ini menampilkan respons nyata dari Spring Boot dan PostgreSQL dengan data contoh. Untuk mencoba antarmuka Flutter Web, ikuti [Cara Menjalankan](#cara-menjalankan).

## Stack

| Layer | Tech |
|-------|------|
| Frontend | Flutter Web 3.19 + `http` package |
| Frontend serve | Node.js 18 + serve@14 |
| Backend | Spring Boot 3.2.3 + Spring Data JPA |
| Database | PostgreSQL 15 |
| Orchestration | Docker Compose v2 |

## Cara Menjalankan

### Prasyarat

- Docker (via WSL di Windows, atau Docker Desktop)
- Git

### Clone & Run

```bash
git clone https://github.com/zzulfiqor/docker_flutter_springboot.git
cd docker_flutter_springboot
```

Buat file `.env` dari template:

```bash
cp .env.example .env
```

> Isi credential di `.env` sesuai kebutuhan. Default sudah siap untuk lokal.

Jalankan semua service:

```bash
# Dari Windows (WSL)
wsl -- docker compose up -d

# Atau build ulang dari awal
wsl -- docker compose up --build -d
```

Tunggu ~1-2 menit sampai semua container `healthy`.

### Akses

| Service | URL |
|---------|-----|
| Flutter Web UI | http://localhost:3000 |
| REST API | http://localhost:8181/api/products |

## Perintah Berguna

```bash
# Cek status container
wsl -- docker compose ps

# Lihat logs backend
wsl -- docker compose logs backend -f

# Lihat logs semua service
wsl -- docker compose logs -f

# Stop semua (data DB tetap ada)
wsl -- docker compose down

# Stop + hapus data DB
wsl -- docker compose down -v

# Rebuild satu service
wsl -- docker compose build backend
wsl -- docker compose build frontend
```

## Struktur Project

```
docker_flutter_springboot/
├── frontend/                  # Flutter Web app
│   ├── lib/main.dart          # CRUD UI (Model, API, ListPage, FormDialog)
│   ├── web/index.html         # Flutter Web template
│   ├── pubspec.yaml
│   └── Dockerfile             # Multi-stage: Flutter build → Node.js serve
├── backend/                   # Spring Boot REST API
│   ├── src/main/java/com/example/product/
│   │   ├── Product.java
│   │   ├── ProductRepository.java
│   │   ├── ProductService.java
│   │   ├── ProductController.java
│   │   ├── ProductNotFoundException.java
│   │   └── WebConfig.java     # CORS config
│   ├── pom.xml
│   └── Dockerfile             # Multi-stage: Maven build → JRE Alpine run
├── docker-compose.yml
├── .env                       # Credentials (tidak di-commit)
└── .env.example               # Template credential
```

## API Endpoints

Base URL: `http://localhost:8181`

| Method | Endpoint | Response | Deskripsi |
|--------|----------|----------|-----------|
| GET | `/api/products` | 200 | List semua product |
| GET | `/api/products/{id}` | 200 / 404 | Detail product |
| POST | `/api/products` | 201 / 400 | Tambah product |
| PUT | `/api/products/{id}` | 200 / 400 / 404 | Update product |
| DELETE | `/api/products/{id}` | 204 / 404 | Hapus product |

Contoh request:

```bash
# List semua
curl http://localhost:8181/api/products

# Tambah product
curl -X POST http://localhost:8181/api/products \
  -H "Content-Type: application/json" \
  -d '{"name":"Widget","price":9.99,"stock":50}'

# Update
curl -X PUT http://localhost:8181/api/products/1 \
  -H "Content-Type: application/json" \
  -d '{"name":"Widget Pro","price":14.99,"stock":30}'

# Hapus
curl -X DELETE http://localhost:8181/api/products/1
```

## Catatan

- **Port backend `8181`** (bukan 8080) untuk menghindari konflik dengan service lain yang mungkin sudah berjalan di port 8080.
- **Data PostgreSQL** tersimpan di Docker named volume `pgdata` — tetap ada setelah `docker compose down`. Hapus dengan `docker compose down -v`.
- **Credential di `.env`** adalah default demo — ganti sebelum digunakan di lingkungan production.
- **Local development** (tanpa Docker) membutuhkan Java 17+ untuk menjalankan Maven test. Backend dikompilasi dengan JDK 21 di dalam Docker.
