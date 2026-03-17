# Dockerized Flutter Web + Spring Boot + PostgreSQL Implementation Plan

> **For agentic workers:** REQUIRED: Use superpowers:subagent-driven-development (if subagents available) or superpowers:executing-plans to implement this plan. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a working monorepo demo with Flutter Web CRUD frontend + Spring Boot REST backend + PostgreSQL, all orchestrated by Docker Compose with a single `docker compose up --build`.

**Architecture:** Three Docker services (db, backend, frontend) in a shared bridge network. Backend exposes a Product CRUD REST API on port 8080. Frontend Flutter Web app served via Node.js `serve` on port 3000 communicates with the backend. PostgreSQL uses a named volume for data persistence.

**Tech Stack:** Flutter 3.19, Dart `http` package, Spring Boot 3.x, Spring Data JPA, PostgreSQL 15, Docker multi-stage builds, Docker Compose v2, Node.js 18 + serve@14, Maven 3.9 + JDK 21.

---

## Chunk 1: Root Infra Files

### Task 1: .gitignore

**Files:**
- Create: `docker_flutter_springboot/.gitignore`

- [ ] **Step 1: Create .gitignore**

```gitignore
# Environment
.env

# Flutter
frontend/.dart_tool/
frontend/build/
frontend/.flutter-plugins
frontend/.flutter-plugins-dependencies
frontend/.packages
frontend/pubspec.lock

# Java/Maven
backend/target/
backend/.mvn/
backend/*.iml
backend/.idea/

# IDE
.idea/
*.iml
.vscode/

# OS
.DS_Store
Thumbs.db
```

- [ ] **Step 2: Commit**

```bash
cd docker_flutter_springboot
git add .gitignore
git commit -m "chore: add .gitignore"
```

---

### Task 2: .env files

**Files:**
- Create: `docker_flutter_springboot/.env`
- Create: `docker_flutter_springboot/.env.example`

- [ ] **Step 1: Create .env**

```env
POSTGRES_DB=product_db
POSTGRES_USER=admin
POSTGRES_PASSWORD=secret123
SPRING_DATASOURCE_URL=jdbc:postgresql://db:5432/product_db
SPRING_DATASOURCE_USERNAME=admin
SPRING_DATASOURCE_PASSWORD=secret123
APP_CORS_ALLOWED_ORIGINS=http://localhost:3000
```

- [ ] **Step 2: Create .env.example**

```env
POSTGRES_DB=
POSTGRES_USER=
POSTGRES_PASSWORD=
SPRING_DATASOURCE_URL=jdbc:postgresql://db:5432/<POSTGRES_DB>
SPRING_DATASOURCE_USERNAME=
SPRING_DATASOURCE_PASSWORD=
APP_CORS_ALLOWED_ORIGINS=http://localhost:3000
```

- [ ] **Step 3: Commit**

```bash
git add .env.example
git commit -m "chore: add .env.example template"
```

> Note: `.env` is NOT committed (covered by .gitignore).

---

### Task 3: docker-compose.yml

**Files:**
- Create: `docker_flutter_springboot/docker-compose.yml`

- [ ] **Step 1: Create docker-compose.yml**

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
    ports:
      - "8080:8080"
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
    ports:
      - "3000:3000"
    networks: [app-network]

volumes:
  pgdata:

networks:
  app-network:
    driver: bridge
```

- [ ] **Step 2: Commit**

```bash
git add docker-compose.yml
git commit -m "chore: add docker-compose.yml with healthchecks and volume"
```

---

## Chunk 2: Spring Boot Backend

### Task 4: pom.xml

**Files:**
- Create: `backend/pom.xml`

- [ ] **Step 1: Create pom.xml**

```xml
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0"
         xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:schemaLocation="http://maven.apache.org/POM/4.0.0 https://maven.apache.org/xsd/maven-4.0.0.xsd">
  <modelVersion>4.0.0</modelVersion>

  <parent>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-parent</artifactId>
    <version>3.2.3</version>
    <relativePath/>
  </parent>

  <groupId>com.example</groupId>
  <artifactId>product</artifactId>
  <version>0.0.1-SNAPSHOT</version>
  <name>product</name>

  <properties>
    <java.version>21</java.version>
  </properties>

  <dependencies>
    <dependency>
      <groupId>org.springframework.boot</groupId>
      <artifactId>spring-boot-starter-web</artifactId>
    </dependency>
    <dependency>
      <groupId>org.springframework.boot</groupId>
      <artifactId>spring-boot-starter-data-jpa</artifactId>
    </dependency>
    <dependency>
      <groupId>org.springframework.boot</groupId>
      <artifactId>spring-boot-starter-validation</artifactId>
    </dependency>
    <dependency>
      <groupId>org.springframework.boot</groupId>
      <artifactId>spring-boot-starter-actuator</artifactId>
    </dependency>
    <dependency>
      <groupId>org.postgresql</groupId>
      <artifactId>postgresql</artifactId>
      <scope>runtime</scope>
    </dependency>

    <!-- Test -->
    <dependency>
      <groupId>org.springframework.boot</groupId>
      <artifactId>spring-boot-starter-test</artifactId>
      <scope>test</scope>
    </dependency>
    <dependency>
      <groupId>com.h2database</groupId>
      <artifactId>h2</artifactId>
      <scope>test</scope>
    </dependency>
  </dependencies>

  <build>
    <plugins>
      <plugin>
        <groupId>org.springframework.boot</groupId>
        <artifactId>spring-boot-maven-plugin</artifactId>
      </plugin>
    </plugins>
  </build>
</project>
```

- [ ] **Step 2: Commit**

```bash
git add backend/pom.xml
git commit -m "chore: add Spring Boot pom.xml"
```

---

### Task 5: application.properties + main class

**Files:**
- Create: `backend/src/main/resources/application.properties`
- Create: `backend/src/main/java/com/example/product/ProductApplication.java`
- Create: `backend/src/test/resources/application-test.properties`

- [ ] **Step 1: Create application.properties**

```properties
spring.datasource.url=${SPRING_DATASOURCE_URL}
spring.datasource.username=${SPRING_DATASOURCE_USERNAME}
spring.datasource.password=${SPRING_DATASOURCE_PASSWORD}
spring.jpa.hibernate.ddl-auto=update
spring.jpa.show-sql=false
management.endpoints.web.exposure.include=health
app.cors.allowed-origins=${APP_CORS_ALLOWED_ORIGINS}
```

- [ ] **Step 2: Create application-test.properties** (H2 in-memory for tests)

```properties
spring.datasource.url=jdbc:h2:mem:testdb;DB_CLOSE_DELAY=-1
spring.datasource.driver-class-name=org.h2.Driver
spring.datasource.username=sa
spring.datasource.password=
spring.jpa.database-platform=org.hibernate.dialect.H2Dialect
spring.jpa.hibernate.ddl-auto=create-drop
app.cors.allowed-origins=http://localhost:3000
```

- [ ] **Step 3: Create ProductApplication.java**

```java
package com.example.product;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@SpringBootApplication
public class ProductApplication {
    public static void main(String[] args) {
        SpringApplication.run(ProductApplication.class, args);
    }
}
```

- [ ] **Step 4: Commit**

```bash
git add backend/src/
git commit -m "chore: add Spring Boot main class and application properties"
```

---

### Task 6: Product entity + repository

**Files:**
- Create: `backend/src/main/java/com/example/product/Product.java`
- Create: `backend/src/main/java/com/example/product/ProductRepository.java`

- [ ] **Step 1: Create Product.java**

```java
package com.example.product;

import jakarta.persistence.*;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import java.math.BigDecimal;

@Entity
@Table(name = "product")
public class Product {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @NotBlank(message = "Name must not be blank")
    private String name;

    @DecimalMin(value = "0.0", message = "Price must be >= 0")
    @Column(precision = 10, scale = 2)
    private BigDecimal price;

    @Min(value = 0, message = "Stock must be >= 0")
    private Integer stock;

    public Product() {}

    public Product(String name, BigDecimal price, Integer stock) {
        this.name = name;
        this.price = price;
        this.stock = stock;
    }

    public Long getId() { return id; }
    public String getName() { return name; }
    public void setName(String name) { this.name = name; }
    public BigDecimal getPrice() { return price; }
    public void setPrice(BigDecimal price) { this.price = price; }
    public Integer getStock() { return stock; }
    public void setStock(Integer stock) { this.stock = stock; }
}
```

- [ ] **Step 2: Create ProductRepository.java**

```java
package com.example.product;

import org.springframework.data.jpa.repository.JpaRepository;

public interface ProductRepository extends JpaRepository<Product, Long> {}
```

- [ ] **Step 3: Commit**

```bash
git add backend/src/main/java/com/example/product/Product.java
git add backend/src/main/java/com/example/product/ProductRepository.java
git commit -m "feat: add Product entity and repository"
```

---

### Task 7: ProductService

**Files:**
- Create: `backend/src/main/java/com/example/product/ProductService.java`
- Create: `backend/src/test/java/com/example/product/ProductServiceTest.java`

- [ ] **Step 1: Write failing test**

```java
package com.example.product;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class ProductServiceTest {

    @Mock ProductRepository repo;
    @InjectMocks ProductService service;

    @Test
    void findAll_returnsList() {
        var p = new Product("Widget", new BigDecimal("9.99"), 10);
        when(repo.findAll()).thenReturn(List.of(p));
        assertThat(service.findAll()).containsExactly(p);
    }

    @Test
    void findById_existingId_returnsProduct() {
        var p = new Product("Widget", new BigDecimal("9.99"), 10);
        when(repo.findById(1L)).thenReturn(Optional.of(p));
        assertThat(service.findById(1L)).isEqualTo(p);
    }

    @Test
    void findById_missingId_throwsException() {
        when(repo.findById(99L)).thenReturn(Optional.empty());
        assertThatThrownBy(() -> service.findById(99L))
            .isInstanceOf(ProductNotFoundException.class);
    }

    @Test
    void save_persistsAndReturnsProduct() {
        var p = new Product("Widget", new BigDecimal("9.99"), 10);
        when(repo.save(p)).thenReturn(p);
        assertThat(service.save(p)).isEqualTo(p);
    }

    @Test
    void update_existingId_updatesAndReturnsProduct() {
        var existing = new Product("Old", new BigDecimal("1.00"), 5);
        var updated = new Product("New", new BigDecimal("2.00"), 10);
        when(repo.findById(1L)).thenReturn(Optional.of(existing));
        when(repo.save(existing)).thenReturn(existing);
        var result = service.update(1L, updated);
        assertThat(result.getName()).isEqualTo("New");
        assertThat(result.getPrice()).isEqualByComparingTo("2.00");
        assertThat(result.getStock()).isEqualTo(10);
    }

    @Test
    void update_missingId_throwsException() {
        when(repo.findById(99L)).thenReturn(Optional.empty());
        assertThatThrownBy(() -> service.update(99L, new Product("X", new BigDecimal("1.00"), 1)))
            .isInstanceOf(ProductNotFoundException.class);
    }

    @Test
    void delete_existingId_deletesProduct() {
        when(repo.existsById(1L)).thenReturn(true);
        service.delete(1L);
        verify(repo).deleteById(1L);
    }

    @Test
    void delete_missingId_throwsException() {
        when(repo.existsById(99L)).thenReturn(false);
        assertThatThrownBy(() -> service.delete(99L))
            .isInstanceOf(ProductNotFoundException.class);
    }
}
```

- [ ] **Step 2: Run test — expect FAIL**

```bash
cd backend
mvn test -Dtest=ProductServiceTest -q 2>&1 | tail -5
```
Expected: compilation error (ProductService, ProductNotFoundException not found)

- [ ] **Step 3: Create ProductNotFoundException.java**

```java
package com.example.product;

public class ProductNotFoundException extends RuntimeException {
    public ProductNotFoundException(Long id) {
        super("Product not found: " + id);
    }
}
```

- [ ] **Step 4: Create ProductService.java**

```java
package com.example.product;

import org.springframework.stereotype.Service;
import java.util.List;

@Service
public class ProductService {

    private final ProductRepository repo;

    public ProductService(ProductRepository repo) {
        this.repo = repo;
    }

    public List<Product> findAll() {
        return repo.findAll();
    }

    public Product findById(Long id) {
        return repo.findById(id)
            .orElseThrow(() -> new ProductNotFoundException(id));
    }

    public Product save(Product product) {
        return repo.save(product);
    }

    public Product update(Long id, Product updated) {
        Product existing = findById(id);
        existing.setName(updated.getName());
        existing.setPrice(updated.getPrice());
        existing.setStock(updated.getStock());
        return repo.save(existing);
    }

    public void delete(Long id) {
        if (!repo.existsById(id)) throw new ProductNotFoundException(id);
        repo.deleteById(id);
    }
}
```

- [ ] **Step 5: Run test — expect PASS**

```bash
mvn test -Dtest=ProductServiceTest -q 2>&1 | tail -5
```
Expected: `BUILD SUCCESS`

- [ ] **Step 6: Commit**

```bash
git add backend/src/
git commit -m "feat: add ProductService and ProductNotFoundException with tests"
```

---

### Task 8: ProductController + CORS config

**Files:**
- Create: `backend/src/main/java/com/example/product/ProductController.java`
- Create: `backend/src/main/java/com/example/product/WebConfig.java`
- Create: `backend/src/test/java/com/example/product/ProductControllerTest.java`

- [ ] **Step 1: Write failing integration test**

```java
package com.example.product;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;

import java.math.BigDecimal;
import java.util.Map;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class ProductControllerTest {

    @Autowired MockMvc mvc;
    @Autowired ObjectMapper mapper;
    @Autowired ProductRepository repo;

    @BeforeEach
    void setUp() {
        repo.deleteAll();
    }

    @Test
    void getAll_returnsEmptyList() throws Exception {
        mvc.perform(get("/api/products"))
           .andExpect(status().isOk())
           .andExpect(content().json("[]"));
    }

    @Test
    void createProduct_validInput_returns201() throws Exception {
        var body = Map.of("name", "Widget", "price", 9.99, "stock", 10);
        mvc.perform(post("/api/products")
               .contentType(MediaType.APPLICATION_JSON)
               .content(mapper.writeValueAsString(body)))
           .andExpect(status().isCreated())
           .andExpect(jsonPath("$.name").value("Widget"))
           .andExpect(jsonPath("$.id").isNumber());
    }

    @Test
    void createProduct_blankName_returns400() throws Exception {
        var body = Map.of("name", "", "price", 9.99, "stock", 10);
        mvc.perform(post("/api/products")
               .contentType(MediaType.APPLICATION_JSON)
               .content(mapper.writeValueAsString(body)))
           .andExpect(status().isBadRequest());
    }

    @Test
    void getById_existingId_returns200() throws Exception {
        var saved = repo.save(new Product("Gadget", new BigDecimal("19.99"), 5));
        mvc.perform(get("/api/products/" + saved.getId()))
           .andExpect(status().isOk())
           .andExpect(jsonPath("$.name").value("Gadget"));
    }

    @Test
    void getById_notFound_returns404() throws Exception {
        mvc.perform(get("/api/products/999999"))
           .andExpect(status().isNotFound());
    }

    @Test
    void updateProduct_existingId_returns200() throws Exception {
        var saved = repo.save(new Product("Old Name", new BigDecimal("5.00"), 3));
        var body = Map.of("name", "New Name", "price", 7.50, "stock", 8);
        mvc.perform(put("/api/products/" + saved.getId())
               .contentType(MediaType.APPLICATION_JSON)
               .content(mapper.writeValueAsString(body)))
           .andExpect(status().isOk())
           .andExpect(jsonPath("$.name").value("New Name"));
    }

    @Test
    void updateProduct_notFound_returns404() throws Exception {
        var body = Map.of("name", "X", "price", 1.0, "stock", 1);
        mvc.perform(put("/api/products/999999")
               .contentType(MediaType.APPLICATION_JSON)
               .content(mapper.writeValueAsString(body)))
           .andExpect(status().isNotFound());
    }

    @Test
    void deleteProduct_existingId_returns204() throws Exception {
        var saved = repo.save(new Product("ToDelete", new BigDecimal("1.00"), 1));
        mvc.perform(delete("/api/products/" + saved.getId()))
           .andExpect(status().isNoContent());
    }

    @Test
    void deleteProduct_notFound_returns404() throws Exception {
        mvc.perform(delete("/api/products/999999"))
           .andExpect(status().isNotFound());
    }
}
```

- [ ] **Step 2: Run test — expect FAIL**

```bash
mvn test -Dtest=ProductControllerTest -q 2>&1 | tail -5
```
Expected: FAIL (ProductController not found)

- [ ] **Step 3: Create WebConfig.java**

```java
package com.example.product;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.CorsRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

@Configuration
public class WebConfig implements WebMvcConfigurer {

    @Value("${app.cors.allowed-origins}")
    private String allowedOrigins;

    @Override
    public void addCorsMappings(CorsRegistry registry) {
        registry.addMapping("/api/**")
                .allowedOrigins(allowedOrigins)
                .allowedMethods("GET", "POST", "PUT", "DELETE", "OPTIONS");
    }
}
```

- [ ] **Step 4: Create ProductController.java**

```java
package com.example.product;

import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/products")
public class ProductController {

    private final ProductService service;

    public ProductController(ProductService service) {
        this.service = service;
    }

    @GetMapping
    public List<Product> getAll() {
        return service.findAll();
    }

    @GetMapping("/{id}")
    public Product getById(@PathVariable Long id) {
        return service.findById(id);
    }

    @PostMapping
    public ResponseEntity<Product> create(@Valid @RequestBody Product product) {
        return ResponseEntity.status(HttpStatus.CREATED).body(service.save(product));
    }

    @PutMapping("/{id}")
    public Product update(@PathVariable Long id, @Valid @RequestBody Product product) {
        return service.update(id, product);
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@PathVariable Long id) {
        service.delete(id);
        return ResponseEntity.noContent().build();
    }

    @ExceptionHandler(ProductNotFoundException.class)
    public ResponseEntity<String> handleNotFound(ProductNotFoundException ex) {
        return ResponseEntity.status(HttpStatus.NOT_FOUND).body(ex.getMessage());
    }
}
```

- [ ] **Step 5: Run test — expect PASS**

```bash
mvn test -Dtest=ProductControllerTest -q 2>&1 | tail -5
```
Expected: `BUILD SUCCESS`

- [ ] **Step 6: Commit**

```bash
git add backend/src/
git commit -m "feat: add ProductController with CRUD endpoints and CORS config"
```

---

### Task 9: Backend Dockerfile

**Files:**
- Create: `backend/Dockerfile`

- [ ] **Step 1: Create Dockerfile**

```dockerfile
# Stage 1: Build
FROM maven:3.9-eclipse-temurin-21 AS build
WORKDIR /app
COPY pom.xml .
RUN mvn dependency:go-offline -q
COPY src ./src
RUN mvn package -DskipTests -q

# Stage 2: Run
FROM eclipse-temurin:21-jre-alpine
WORKDIR /app
COPY --from=build /app/target/*.jar app.jar
ENTRYPOINT ["java", "-jar", "app.jar"]
```

> Note: `mvn dependency:go-offline` is run separately to cache Maven dependencies as a Docker layer — speeds up rebuilds when only source changes.

- [ ] **Step 2: Commit**

```bash
git add backend/Dockerfile
git commit -m "chore: add backend multi-stage Dockerfile"
```

---

## Chunk 3: Flutter Web Frontend

### Task 10: pubspec.yaml

**Files:**
- Create: `frontend/pubspec.yaml`

- [ ] **Step 1: Create pubspec.yaml**

```yaml
name: product_app
description: Flutter Web CRUD demo for Product

publish_to: 'none'

environment:
  sdk: '>=3.0.0 <4.0.0'

dependencies:
  flutter:
    sdk: flutter
  http: ^1.2.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^3.0.0

flutter:
  uses-material-design: true
```

- [ ] **Step 2: Commit**

```bash
git add frontend/pubspec.yaml
git commit -m "chore: add Flutter pubspec.yaml"
```

---

### Task 11: main.dart — Product CRUD UI

**Files:**
- Create: `frontend/lib/main.dart`

- [ ] **Step 1: Write failing widget test**

Create `frontend/test/widget_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:product_app/main.dart';

void main() {
  testWidgets('App renders ProductListPage title', (tester) async {
    await tester.pumpWidget(const ProductApp());
    expect(find.text('Products'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run test — expect FAIL**

```bash
cd frontend
flutter test test/widget_test.dart 2>&1 | tail -5
```
Expected: FAIL (ProductApp not found)

- [ ] **Step 3: Create main.dart**

```dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const String _baseUrl =
    String.fromEnvironment('API_BASE_URL', defaultValue: 'http://localhost:8080');

void main() {
  runApp(const ProductApp());
}

class ProductApp extends StatelessWidget {
  const ProductApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Product CRUD',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const ProductListPage(),
    );
  }
}

// ─── Model ───────────────────────────────────────────────────────────────────

class Product {
  final int? id;
  final String name;
  final double price;
  final int stock;

  const Product({this.id, required this.name, required this.price, required this.stock});

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id: j['id'] as int?,
        name: j['name'] as String,
        price: (j['price'] as num).toDouble(),
        stock: j['stock'] as int,
      );

  Map<String, dynamic> toJson() => {'name': name, 'price': price, 'stock': stock};
}

// ─── API ─────────────────────────────────────────────────────────────────────

class ProductApi {
  static const _headers = {'Content-Type': 'application/json'};

  static Future<List<Product>> fetchAll() async {
    final res = await http.get(Uri.parse('$_baseUrl/api/products'));
    _checkStatus(res);
    return (jsonDecode(res.body) as List).map((e) => Product.fromJson(e)).toList();
  }

  static Future<Product> fetchOne(int id) async {
    final res = await http.get(Uri.parse('$_baseUrl/api/products/$id'));
    _checkStatus(res);
    return Product.fromJson(jsonDecode(res.body));
  }

  static Future<Product> create(Product p) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/api/products'),
      headers: _headers,
      body: jsonEncode(p.toJson()),
    );
    _checkStatus(res, expectedStatus: 201);
    return Product.fromJson(jsonDecode(res.body));
  }

  static Future<Product> update(int id, Product p) async {
    final res = await http.put(
      Uri.parse('$_baseUrl/api/products/$id'),
      headers: _headers,
      body: jsonEncode(p.toJson()),
    );
    _checkStatus(res);
    return Product.fromJson(jsonDecode(res.body));
  }

  static Future<void> delete(int id) async {
    final res = await http.delete(Uri.parse('$_baseUrl/api/products/$id'));
    _checkStatus(res, expectedStatus: 204);
  }

  static void _checkStatus(http.Response res, {int expectedStatus = 200}) {
    if (res.statusCode != expectedStatus) {
      throw HttpException('HTTP ${res.statusCode}: ${res.body}');
    }
  }
}

class HttpException implements Exception {
  final String message;
  HttpException(this.message);
  @override
  String toString() => message;
}

// ─── List Page ───────────────────────────────────────────────────────────────

class ProductListPage extends StatefulWidget {
  const ProductListPage({super.key});

  @override
  State<ProductListPage> createState() => _ProductListPageState();
}

class _ProductListPageState extends State<ProductListPage> {
  List<Product> _products = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() => _loading = true);
    try {
      final list = await ProductApi.fetchAll();
      setState(() => _products = list);
    } catch (e) {
      _showError(e.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  Future<void> _openForm({Product? existing}) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => ProductFormDialog(existing: existing),
    );
    if (saved == true) _loadProducts();
  }

  Future<void> _confirmDelete(Product p) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Product'),
        content: Text('Delete "${p.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _loading = true);
    try {
      await ProductApi.delete(p.id!);
      _loadProducts();
    } catch (e) {
      _showError(e.toString());
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Products')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _products.isEmpty
              ? const Center(child: Text('No products. Add one!'))
              : SingleChildScrollView(
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('ID')),
                      DataColumn(label: Text('Name')),
                      DataColumn(label: Text('Price')),
                      DataColumn(label: Text('Stock')),
                      DataColumn(label: Text('Actions')),
                    ],
                    rows: _products
                        .map((p) => DataRow(cells: [
                              DataCell(Text('${p.id}')),
                              DataCell(Text(p.name)),
                              DataCell(Text(p.price.toStringAsFixed(2))),
                              DataCell(Text('${p.stock}')),
                              DataCell(Row(children: [
                                IconButton(
                                  icon: const Icon(Icons.edit),
                                  onPressed: _loading ? null : () => _openForm(existing: p),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete),
                                  onPressed: _loading ? null : () => _confirmDelete(p),
                                ),
                              ])),
                            ]))
                        .toList(),
                  ),
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _loading ? null : () => _openForm(),
        child: const Icon(Icons.add),
      ),
    );
  }
}

// ─── Form Dialog ─────────────────────────────────────────────────────────────

class ProductFormDialog extends StatefulWidget {
  final Product? existing;
  const ProductFormDialog({super.key, this.existing});

  @override
  State<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _stock;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.existing?.name ?? '');
    _price = TextEditingController(text: widget.existing?.price.toStringAsFixed(2) ?? '');
    _stock = TextEditingController(text: widget.existing?.stock.toString() ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _stock.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final p = Product(
      name: _name.text.trim(),
      price: double.parse(_price.text),
      stock: int.parse(_stock.text),
    );
    try {
      if (widget.existing == null) {
        await ProductApi.create(p);
      } else {
        await ProductApi.update(widget.existing!.id!, p);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return AlertDialog(
      title: Text(isEdit ? 'Edit Product' : 'Add Product'),
      content: Form(
        key: _formKey,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Name'),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
          ),
          TextFormField(
            controller: _price,
            decoration: const InputDecoration(labelText: 'Price'),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: (v) {
              final n = double.tryParse(v ?? '');
              if (n == null || n < 0) return 'Enter a valid price >= 0';
              return null;
            },
          ),
          TextFormField(
            controller: _stock,
            decoration: const InputDecoration(labelText: 'Stock'),
            keyboardType: TextInputType.number,
            validator: (v) {
              final n = int.tryParse(v ?? '');
              if (n == null || n < 0) return 'Enter a valid stock >= 0';
              return null;
            },
          ),
        ]),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(isEdit ? 'Update' : 'Add'),
        ),
      ],
    );
  }
}
```

- [ ] **Step 4: Run widget test — expect PASS**

```bash
flutter test test/widget_test.dart 2>&1 | tail -5
```
Expected: `All tests passed!`

- [ ] **Step 5: Commit**

```bash
git add frontend/lib/main.dart frontend/test/widget_test.dart
git commit -m "feat: add Flutter Web Product CRUD UI"
```

---

### Task 12: Frontend Dockerfile

**Files:**
- Create: `frontend/Dockerfile`

- [ ] **Step 1: Create Dockerfile**

```dockerfile
# Stage 1: Build Flutter Web
FROM ghcr.io/cirruslabs/flutter:3.19.0 AS build
WORKDIR /app
COPY pubspec.yaml .
RUN flutter pub get
COPY . .
RUN flutter build web --release --dart-define=API_BASE_URL=http://localhost:8080

# Stage 2: Serve with Node.js
FROM node:18-alpine
WORKDIR /app
RUN npm install -g serve@14
COPY --from=build /app/build/web ./build/web
EXPOSE 3000
CMD ["serve", "-s", "build/web", "-l", "3000"]
```

> Note: `flutter pub get` is run before `COPY . .` to cache the pub cache layer separately from source changes.

- [ ] **Step 2: Commit**

```bash
git add frontend/Dockerfile
git commit -m "chore: add frontend multi-stage Dockerfile"
```

---

## Chunk 4: Integration Smoke Test

### Task 13: Smoke test — docker compose up --build

- [ ] **Step 1: Ensure Docker Desktop is running**

- [ ] **Step 2: Build and start all services**

```bash
cd docker_flutter_springboot
docker compose up --build -d
```

- [ ] **Step 3: Wait for all services healthy (up to ~3 minutes)**

```bash
docker compose ps
```
Expected: all 3 services show `healthy`

- [ ] **Step 4: Test backend health**

```bash
curl http://localhost:8080/actuator/health
```
Expected: `{"status":"UP"}`

- [ ] **Step 5: Test products API**

```bash
curl http://localhost:8080/api/products
```
Expected: `[]`

- [ ] **Step 6: Create a product**

```bash
curl -X POST http://localhost:8080/api/products \
  -H "Content-Type: application/json" \
  -d '{"name":"Widget","price":9.99,"stock":50}'
```
Expected: HTTP 201, JSON with `id` field

- [ ] **Step 7: Update the created product**

```bash
# Replace <ID> with the id returned in Step 6
curl -s -o /dev/null -w "%{http_code}" -X PUT http://localhost:8080/api/products/<ID> \
  -H "Content-Type: application/json" \
  -d '{"name":"Widget Pro","price":14.99,"stock":30}'
```
Expected: `200`

```bash
curl http://localhost:8080/api/products/<ID>
```
Expected: JSON with `"name":"Widget Pro"`

- [ ] **Step 8: Delete the product**

```bash
curl -s -o /dev/null -w "%{http_code}" -X DELETE http://localhost:8080/api/products/<ID>
```
Expected: `204`

```bash
curl http://localhost:8080/api/products/<ID>
```
Expected: `404`

- [ ] **Step 9: Test validation — blank name**

```bash
curl -X POST http://localhost:8080/api/products \
  -H "Content-Type: application/json" \
  -d '{"name":"","price":9.99,"stock":50}'
```
Expected: HTTP 400

- [ ] **Step 10: Test 404 — get non-existent product**

```bash
curl -o /dev/null -s -w "%{http_code}" http://localhost:8080/api/products/999999
```
Expected: `404`

- [ ] **Step 11: Open Flutter Web in browser**

Navigate to `http://localhost:3000`. Open browser DevTools → Console tab — no CORS errors. Product table should render (may be empty if Widget was deleted in Step 8; add a new product to verify UI works).

- [ ] **Step 12: Test volume persistence**

```bash
docker compose down
docker compose up -d
```
Wait for all services healthy, then:
```bash
curl http://localhost:8080/api/products
```
Expected: Previously added product still present (data survived `down` + `up`)

- [ ] **Step 13: Final commit**

```bash
git add -A
git commit -m "chore: project complete — all smoke tests passing"
```
