# Stage 1: Build Stage
FROM node:20-bookworm-slim AS builder

WORKDIR /app

# Install OpenSSL so Prisma generates the matching query engine binary
RUN apt-get update -y && apt-get install -y --no-install-recommends openssl && rm -rf /var/lib/apt/lists/*

# Copy package files and install ALL dependencies (including devDependencies)
COPY package*.json ./
RUN npm ci

# Copy Prisma schema for client generation
COPY prisma ./prisma/
RUN npx prisma generate

# Copy source code and config, then compile TypeScript
COPY . .
RUN npm run build

# Stage 2: Production Runner Stage
FROM node:20-bookworm-slim

WORKDIR /app

# Install OpenSSL for Prisma runtime
RUN apt-get update -y && apt-get install -y --no-install-recommends openssl && rm -rf /var/lib/apt/lists/*

# Install only production dependencies
COPY package*.json ./
RUN npm ci --omit=dev && npm cache clean --force

# Copy compiled JS, Prisma schema, and generated Prisma client
COPY --chown=node:node --from=builder /app/dist ./dist
COPY --chown=node:node --from=builder /app/prisma ./prisma
COPY --chown=node:node --from=builder /app/node_modules/.prisma ./node_modules/.prisma

ENV NODE_ENV=production
ARG PORT=4000
ENV PORT=${PORT}
EXPOSE ${PORT}

# Run as non-root user (inject environment variables at runtime)
USER node

CMD ["npm", "start"]
