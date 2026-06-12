# Workspace

## Overview

pnpm workspace monorepo using TypeScript. The main application is **Nexor** (Arabic brand name: نيكسور) — a fully Arabic RTL trading platform with dark fintech UI (deep navy + gold/emerald). Formerly "Zyrox".

## Stack

- **Monorepo tool**: pnpm workspaces
- **Node.js version**: 24
- **Package manager**: pnpm
- **TypeScript version**: 5.9
- **API framework**: Express 5
- **Database**: PostgreSQL + Drizzle ORM
- **Validation**: Zod (`zod/v4`), `drizzle-zod`
- **API codegen**: Orval (from OpenAPI spec)
- **Build**: esbuild (CJS bundle)
- **Frontend**: React + Vite + TailwindCSS + Wouter (routing)
- **Auth**: JWT (jsonwebtoken + bcryptjs)

## Key Commands

- `pnpm run typecheck` — full typecheck across all packages
- `pnpm run build` — typecheck + build all packages
- `pnpm --filter @workspace/api-spec run codegen` — regenerate API hooks and Zod schemas from OpenAPI spec
- `pnpm --filter @workspace/db run push` — push DB schema changes (dev only)
- `pnpm --filter @workspace/api-server run dev` — run API server locally

## Zyrox Application

### Features
- Full Arabic UI (RTL), dark fintech theme (navy + gold/teal)
- JWT authentication (register + login), suspended-user guard
- Trading page: TradingView chart only
- Markets page: USDT asset price cards only
- Wallet: USDT-only balance, deposit (→ payment instructions), withdrawal form with 10% commission breakdown
- Bots marketplace (Silver $50, Gold $150, Platinum $400)
- Profile page (حسابي): User info + Active bot status + Referral code + Logout
- Referral system (+$2 bonus for both users on registration)
- Payment instructions page (TRON TRC20: TNyrPFeCGLA8mSVpwyFhZ22mfD7aUZUrsA)
- Admin panel (secret code only: `Zyroxmarkets011`):
  - User list with balance editor (set / add / subtract)
  - Bot activation dropdown per user (None / Silver 50%/day / Gold 75%/day / Platinum 125%/day)
  - Suspend / unsuspend accounts
- Auto-profit engine: On `/api/users/me`, computes compound hourly profit since `bot_activated_at` and updates DB balance when change > $0.01

### Admin Access
- URL: `/admin-login` (secret code: `Zyroxmarkets011`)
- Underlying credentials: admin@zyrox.com / Zyroxmarkets011

### DB Schema
- `users`: id, name, email, password, phone, balance, referral_code, referred_by, bot_type, bot_status, bot_activated_at, bot_initial_balance, is_admin, suspended, created_at
- `transactions`: id, user_id, type, amount, created_at
- `wallet_requests`: id, user_id, type (deposit|withdrawal), amount, wallet_address, status (pending|approved|rejected), note, created_at

### Daily Profit Rates (admin-only knowledge)
- Silver: 50%/day
- Gold: 75%/day
- Platinum: 125%/day

### Wallet Multi-Step Flow
- **Deposit**: Amount picker (presets: 50/100/250/500/1000/5000 USDT or custom) → Payment screen (TRON address + copy) → Submit → pending request saved to DB
- **Withdrawal**: Security banner → Amount + wallet address + 10% fee breakdown → Submit → pending request saved to DB; 10% fee must be paid to TRON address first
- **Admin**: Approves/rejects requests via the "الطلبات" tab in admin panel

### Routes
- `GET /api/healthz` — health check
- `POST /api/auth/register` — register user
- `POST /api/auth/login` — login
- `GET /api/users/me` — current user + triggers profit engine (auth)
- `GET /api/wallet/transactions` — transaction history (auth)
- `POST /api/wallet/deposit-request` — create deposit request (auth)
- `POST /api/wallet/withdraw-request` — create withdrawal request (auth, checks balance)
- `POST /api/bots/purchase` — bot purchase instructions (auth)
- `GET /api/admin/users` — list all users (admin)
- `PUT /api/admin/users/:id/balance` — update balance (admin)
- `PUT /api/admin/users/:id/bot` — activate/deactivate bot with profit tracking (admin)
- `PUT /api/admin/users/:id/suspend` — suspend/unsuspend user (admin)
- `GET /api/admin/requests` — list all wallet requests with user info (admin)
- `PUT /api/admin/requests/:id/status` — approve/reject a wallet request (admin)
