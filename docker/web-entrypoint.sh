#!/bin/sh
set -e

echo "⏳ Waiting for PostgreSQL and syncing Prisma schema..."
RETRIES=30
until prisma db push --skip-generate; do
  RETRIES=$((RETRIES - 1))
  if [ "$RETRIES" -le 0 ]; then
    echo "❌ Failed to sync Prisma schema with PostgreSQL after 30 attempts."
    exit 1
  fi
  echo "   PostgreSQL not ready yet, retrying in 2s... ($RETRIES left)"
  sleep 2
done

echo "🌱 Running idempotent initial seed..."
node prisma/seed.cjs

echo "🚀 Starting Lingo Bridge Next.js server on port ${PORT:-3000}..."
exec node server.js
