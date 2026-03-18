# Stage 1: Build Flutter Web
FROM ghcr.io/cirruslabs/flutter:3.19.0 AS build
WORKDIR /app
COPY pubspec.yaml .
RUN flutter pub get
COPY . .
RUN flutter build web --release --dart-define=API_BASE_URL=http://localhost:8181

# Stage 2: Serve with Node.js
FROM node:18-alpine
WORKDIR /app
RUN npm install -g serve@14
COPY --from=build /app/build/web ./build/web
EXPOSE 3000
CMD ["serve", "-s", "build/web", "-l", "3000"]
