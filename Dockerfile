# ════════════════════════════════════════════════════════════════
# Nexor Trading Platform — Multi-Stage Production Dockerfile
# ════════════════════════════════════════════════════════════════

# ── Stage 1: Install workspace dependencies ──────────────────────
FROM node:24-alpine AS deps

RUN npm install -g pnpm@10 --quiet

WORKDIR /app

# Copy only manifests first to maximise Docker layer cache hits
COPY package.json pnpm-workspace.yaml pnpm-lock.yaml ./

# Copy package manifests of every workspace package used by the
# api-server (pnpm needs them to resolve the dependency graph)
COPY lib/db/package.json            ./lib/db/
COPY lib/api-zod/package.json       ./lib/api-zod/
COPY artifacts/api-server/package.json ./artifacts/api-server/

# Install production + dev deps (dev needed for esbuild bundler)
RUN pnpm install --frozen-lockfile

# ── Stage 2: Bundle the API server with esbuild ──────────────────
FROM node:24-alpine AS builder

RUN npm install -g pnpm@10 --quiet

WORKDIR /app

# Bring in installed node_modules from deps stage
COPY --from=deps /app/node_modules             ./node_modules
COPY --from=deps /app/lib/db/node_modules      ./lib/db/node_modules
COPY --from=deps /app/lib/api-zod/node_modules ./lib/api-zod/node_modules
COPY --from=deps /app/artifacts/api-server/node_modules ./artifacts/api-server/node_modules

# Copy workspace config + full source
COPY package.json pnpm-workspace.yaml pnpm-lock.yaml ./
COPY lib/         ./lib/
COPY artifacts/api-server/ ./artifacts/api-server/

# Run the esbuild bundle (outputs to artifacts/api-server/dist/)
RUN pnpm --filter @workspace/api-server run build

# ── Stage 3: Minimal production runtime image ────────────────────
FROM node:24-alpine AS runner

# Security: run as non-root user
RUN addgroup --system --gid 1001 nexor && \
    adduser  --system --uid 1001 nexor

WORKDIR /app

ENV NODE_ENV=production

# Copy only the bundled output (single ESM file + pino transports)
COPY --from=builder --chown=nexor:nexor \
     /app/artifacts/api-server/dist ./dist

USER nexor

EXPOSE 8080

# Healthcheck so orchestrators know when the service is ready
HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
  CMD wget -qO- http://localhost:8080/api/healthz || exit 1

CMD ["node", "--enable-source-maps", "./dist/index.mjs"]
