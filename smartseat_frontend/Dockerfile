# ---------- Stage 1: Build ----------
FROM node:20-alpine AS builder

WORKDIR /app

# Copy dependency manifests first (for better caching)
COPY package*.json ./

# Clean install dependencies (lockfile respected)
RUN rm -rf node_modules \
    && npm ci --legacy-peer-deps \
    && npm ls axios || npm install axios@latest --save

# Copy source code
COPY . .

# Build frontend
RUN npm run build

# ---------- Stage 2: Serve ----------
FROM nginx:alpine

# Custom Nginx config for SPA routing
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Copy build output from builder stage
COPY --from=builder /app/build /usr/share/nginx/html

EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]

