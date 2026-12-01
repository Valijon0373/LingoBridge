# ==============================================================================
# Lingo Bridge Standalone Telegram Bot — Production Dockerfile
# Build context: repository root (.)
# ==============================================================================

FROM node:22-alpine
RUN apk add --no-cache openssl libc6-compat
WORKDIR /app

ENV NODE_ENV=production

# Install dependencies & generate Prisma Client matching the web app schema
COPY package.json package-lock.json ./
COPY prisma ./prisma
RUN npm ci && npx prisma generate

# Copy standalone bot source code
COPY telegram-bot ./telegram-bot

WORKDIR /app/telegram-bot

CMD ["npx", "tsx", "src/index.ts"]
