# ==============================================================================
# Lingo Bridge Web Application — Multi-Stage Production Dockerfile
# ==============================================================================

FROM node:22-alpine AS base
RUN apk add --no-cache openssl libc6-compat
WORKDIR /app

# 1. Install dependencies & generate Prisma Client
FROM base AS deps
COPY package.json package-lock.json ./
COPY prisma ./prisma
RUN npm ci && npx prisma generate

# 2. Build Next.js standalone app & compile seed script
FROM base AS builder
ENV NEXT_TELEMETRY_DISABLED=1
COPY --from=deps /app/node_modules ./node_modules
COPY . .
RUN mkdir -p public

# NEXT_PUBLIC_* qiymatlari build vaqtida JS kodiga yoziladi (.env .dockerignore da),
# shuning uchun ular compose'dagi build.args orqali uzatiladi.
ARG NEXT_PUBLIC_APP_URL
ARG NEXT_PUBLIC_SUPPORT_PHONE
ARG NEXT_PUBLIC_SUPPORT_TELEGRAM
ARG NEXT_PUBLIC_TELEGRAM_BOT_USERNAME
ENV NEXT_PUBLIC_APP_URL=$NEXT_PUBLIC_APP_URL \
    NEXT_PUBLIC_SUPPORT_PHONE=$NEXT_PUBLIC_SUPPORT_PHONE \
    NEXT_PUBLIC_SUPPORT_TELEGRAM=$NEXT_PUBLIC_SUPPORT_TELEGRAM \
    NEXT_PUBLIC_TELEGRAM_BOT_USERNAME=$NEXT_PUBLIC_TELEGRAM_BOT_USERNAME

RUN npm run build
RUN npx esbuild prisma/seed.ts --bundle --platform=node --packages=external --outfile=prisma/seed.cjs

# 3. Lean Production Runner
FROM base AS runner
RUN apk add --no-cache curl
WORKDIR /app

ENV NODE_ENV=production
ENV NEXT_TELEMETRY_DISABLED=1
ENV HOSTNAME=0.0.0.0
ENV PORT=3000

# Install exact Prisma CLI version matching package-lock.json for automatic schema push
RUN npm install -g prisma@6.19.3

COPY --from=builder /app/public ./public
COPY --from=builder /app/.next/standalone ./
COPY --from=builder /app/.next/static ./.next/static
COPY --from=builder /app/prisma/schema.prisma ./prisma/schema.prisma
COPY --from=builder /app/prisma/seed.cjs ./prisma/seed.cjs
COPY docker/web-entrypoint.sh ./docker/web-entrypoint.sh

# Normalize CRLF -> LF in case repo was cloned on Windows
RUN sed -i 's/\r$//' ./docker/web-entrypoint.sh && chmod +x ./docker/web-entrypoint.sh

EXPOSE 3000

HEALTHCHECK --interval=20s --timeout=5s --start-period=30s --retries=3 \
  CMD curl -fsS http://127.0.0.1:3000/api/health || exit 1

ENTRYPOINT ["./docker/web-entrypoint.sh"]
