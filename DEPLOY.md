# Lingo Bridge — VDS Serverda Docker orqali ishga tushirish qo‘llanmasi

Ushbu qo‘llanma **Ubuntu / Debian VDS** serverda Lingo Bridge tizimini (PostgreSQL + Next.js veb-platforma + Telegram bot) to‘liq Docker orqali ishga tushirish uchun mo‘ljallangan.

---

## 1. Serverga Docker va Docker Compose o‘rnatish

```bash
sudo apt update && sudo apt install -y ca-certificates curl git
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker $USER
# Qayta kiring yoki:
newgrp docker
docker compose version
```

---

## 2. Loyihani serverga olish va `.env` yaratish

```bash
git clone <YOUR_REPO_URL> lingobridge
cd lingobridge

# .env.example dan .env yaratish
cp .env.example .env

# Kuchli JWT_SECRET generatsiya qilish (nusxalab .env ga qo'ying)
openssl rand -hex 32

# .env faylini tahrirlash
nano .env
```

`.env` faylida albatta o‘zgartiring:
- `NEXT_PUBLIC_APP_URL` — domeningiz (`https://yourdomain.uz`) yoki VDS IP (`http://YOUR_VDS_IP:3000`)
- `POSTGRES_PASSWORD` — kuchli baza paroli
- `JWT_SECRET` — `openssl rand -hex 32` bilan yaratilgan 64 belgili kalit
- `ADMIN_INITIAL_USERNAME` va `ADMIN_INITIAL_PASSWORD` — admin login va paroli
- `TELEGRAM_BOT_TOKEN` va `TELEGRAM_BOT_USERNAME` (`lingo_bridge_spin_bot`)
- `PAYMENT_CARD_NUMBER`, `PAYMENT_CARD_HOLDER`, `PAYMENT_MOCK_ENABLED=false`

> **Eslatma:** Agar Nginx + HTTPS domen ishlatsangiz, `APP_BIND_HOST=127.0.0.1` qoldiring. Agar to‘g‘ridan-to‘g‘ri `http://VDS_IP:3000` orqali ochmoqchi bo‘lsangiz, `APP_BIND_HOST=0.0.0.0` qiling.

---

## 3. Tizimni Docker orqali ishga tushirish

```bash
docker compose up -d --build
```

Birinchi ishga tushganda avtomatik bajariladi:
1. `postgres` konteyneri ishga tushadi va doimiy `lingobridge_pgdata` volume’da saqlanadi.
2. `web` konteyneri Prisma sxemasini bazaga qo‘llaydi (`prisma db push`), boshlang‘ich xizmatlar va admin hisobini yaratadi (`prisma/seed.cjs`) hamda saytni `3000`-portda ochadi.
3. `bot` konteyneri (`@lingo_bridge_spin_bot`) `web` tayyor bo‘lishi bilan avtomatik ishga tushadi.

Holat va loglarni tekshirish:

```bash
docker compose ps
docker compose logs -f web
docker compose logs -f bot
curl http://127.0.0.1:3000/api/health
```

---

## 4. Domen va HTTPS (Nginx + Certbot) — tavsiya etiladi

```bash
sudo apt install -y nginx certbot python3-certbot-nginx
sudo cp deploy/nginx.conf.example /etc/nginx/sites-available/lingobridge
sudo nano /etc/nginx/sites-available/lingobridge   # yourdomain.uz ni o'zgartiring
sudo ln -s /etc/nginx/sites-available/lingobridge /etc/nginx/sites-enabled/
sudo nginx -t && sudo systemctl reload nginx

# Bepul Let's Encrypt SSL sertifikat olish
sudo certbot --nginx -d yourdomain.uz -d www.yourdomain.uz
```

---

## 5. Yangilash va zaxira nusxa (Backup)

### Loyihani yangilash
```bash
git pull
docker compose up -d --build
```

### PostgreSQL zaxira nusxasini olish (barcha fayllar ham shu backup ichida!)
```bash
docker compose exec -T postgres pg_dump -U "$POSTGRES_USER" "$POSTGRES_DB" > backup_$(date +%F).sql
```

### To‘xtatish / qayta ishga tushirish
```bash
docker compose restart
docker compose down        # Ma'lumotlar volume'da saqlanib qoladi
```
