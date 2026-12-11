# Rasxodni deklaratsiya (kirim) bo‘yicha FIFO taqsimlash — texnik dizayn

**Holat:** faqat dizayn hujjati. Kod o‘zgartirilmagan, migratsiya ishga tushirilmagan, jonli bazaga ulanilmagan, commit/push qilinmagan.

**Sana:** 2026-12-11

**Repolar:**
- Frontend: `C:\dev\exim_raw` (qisqacha **FE**)
- Backend: `C:\dev\exim-raw-backend` (qisqacha **BE**)

**Maqsad:** Har bir rasxod qatorini u ishlatgan aniq kirim (deklaratsiya) lotiga bog‘lash; FIFO tartibida taqsimlash; kirim yetmasa hech narsa yozmaslik va aniq kamomad ro‘yxatini qaytarish; Siryolar va buyurtma hujjatlarida deklaratsiya qoldig‘i hamda chiqim tafsilotini ko‘rsatish.

**Qamrovdan tashqari:** kod yozish, migratsiyani bajarish, Neon’ga ulanish, eski ma’lumotlarni haqiqiy backfill qilish, commit/push. Bu hujjat keyingi amalga oshirish bosqichi uchun spetsifikatsiya.

---

## 0. Qisqa xulosa

Hozir `material_expenses` jadvalida rasxod qaysi deklaratsiyadan olinganini ko‘rsatuvchi ustun ham, bog‘lovchi jadval ham yo‘q. `calculate-expenses` har safar eski rasxodlarni o‘chirib, mahsulot retsepti bo‘yicha qayta yozadi; tranzaksiya, FIFO, qoldiq tekshiruvi va kamomad javobi yo‘q (`BE/lib/server.dart:1442-1530`). Shu sababli:

- bitta rasxod bir nechta kirimga bo‘linishi mumkin emas;
- qaysi deklaratsiya qancha sarflangani ko‘rinmaydi;
- kirim yetmasa ham qatorlar yozilib qoladi;
- dalolatnoma ekranida deklaratsiya qo‘lda, eng yangi kirimdan tanlanadi (`FE/lib/screens/dalolatnoma_screen.dart:64-69`), bu FIFO qoidasiga zid.

Taklif: `material_expense_allocations` bog‘lovchi jadvali, `BIGINT` milligramm aniqligidagi miqdor, sof FIFO funksiyasi, har hisoblash uchun alohida `Connection`da `runTx` + `SELECT ... FOR UPDATE`, kamomadda `409` va to‘liq rollback, hamda deklaratsiya qoldig‘i/chiqim tafsiloti endpointlari.

---

## 1. Joriy holat (dalillar bilan)

### 1.1 Ma’lumot modeli

| Jadval | Ustunlar (runtime `CREATE TABLE` bo‘yicha) | Dalil |
|---|---|---|
| `raw_materials` | `id`, `name`, `code`, `unit`, `created_at` | `BE/lib/server.dart:1053-1061` |
| `material_incomes` | `id`, `raw_material_id`, `netto_kg`, `brutto_kg`, `doc_number`, `permit_number`, `income_date`, `created_at` | `BE/lib/server.dart:1064-1077` |
| `product_materials` | `id`, `product_barcode`, `raw_material_id`, `grams_per_unit`, `UNIQUE(product_barcode, raw_material_id)` | `BE/lib/server.dart:1080-1088` |
| `material_expenses` | `id`, `raw_material_id`, `order_id`, `product_barcode`, `quantity_kg`, `created_at` | `BE/lib/server.dart:1091-1100` |
| `orders` | `id`, `order_number`, `partner_id`, `certification_number`, `order_date`, `created_at` | `BE/lib/server.dart:730-737` |
| `order_items` | `id`, `order_id`, `barcode`, `product_name`, `quantity`, `price_usd`, `found` | `BE/lib/server.dart:740-748` |

Muhim kuzatuvlar:

1. **`material_expenses` va `material_incomes` o‘rtasida runtime va migratsiya sxemasida hech qanday FK/bog‘lanish yo‘q.** Runtime sxemada faqat `raw_material_id` va `order_id` FK'lari bor (`BE/lib/server.dart:1091-1100`). `migrations/*.sql` ichida ham bu jadvallar umuman uchramaydi (001–014 fayllar tekshirildi). Jonli bazada qo‘lda qo‘shilgan FK bor-yo‘qligi branch’da tekshiriladi — **TAXMIN**.
2. **Schema drift mavjud.** Kod `material_expenses.expense_date` ustunini ishlatadi (`BE/lib/server.dart:1432`, `1507`, `1563`), lekin runtime `CREATE TABLE`da u yo‘q (`1091-1100`) va migratsiyalarda topilmadi. Xuddi shunday `product_materials.is_active` va `active_from` kodda ishlatiladi (`1318`, `1352`, `1489-1494`), runtime `CREATE`da yo‘q (`1080-1088`). Bu ustunlar jonli bazada qo‘lda qo‘shilgan bo‘lishi mumkin — **TAXMIN**, branch’da tekshirilishi shart.
3. `material_expenses.quantity_kg` — `DECIMAL(12,3)`, ya’ni gramm aniqligi (`BE/lib/server.dart:1097`). `product_materials.grams_per_unit` — `DECIMAL(10,3)` gramm (`1085`). `material_incomes.netto_kg` — `DECIMAL(12,3)` kg (`1068`).
4. Legacy `orders` / `order_items` jadvallari `public` sxemada, factory-hub jadvallari esa `fh` sxemada (`BE/PROJECT.md:87-90`). Siryo jadvallari ham `public`da.

### 1.2 `calculate-expenses` bugungi oqimi

Dalil: `BE/lib/server.dart:1442-1530`.

1. `DELETE FROM material_expenses WHERE order_id=$1` — eski rasxodlar o‘chiriladi (`1449`).
2. `expense_date` body’dan yoki `orders.created_at`dan olinadi (`1451-1468`).
3. `order_items` dan `found=true AND quantity > 0` qatorlar olinadi (`1471-1474`).
4. Har mahsulot uchun `product_materials` dan `is_active=true` va `active_from <= orderDate` birikmalar olinadi (`1487-1497`). Bu yerdagi `orderDate` aslida `expense_date` yoki `orders.created_at`dan olinadi (`1477-1479`); `orders.order_date` ishlatilmaydi.
5. Har bir birikma uchun `quantity_kg = qty * grams_per_unit / 1000` hisoblanib, `material_expenses` ga `INSERT` qilinadi (`1499-1520`).

Kamchiliklar:

| # | Kamchilik | Dalil / oqibat |
|---|---|---|
| P1 | Rasxod kirim lotiga bog‘lanmaydi | `material_expenses`da `material_income_id` yo‘q; alohida jadval ham yo‘q |
| P2 | FIFO yo‘q | Hech qayerda `ORDER BY income_date` yoki qoldiq hisobi yo‘q |
| P3 | Kirim yetarliligi tekshirilmaydi | `quantity_kg` shunchaki yoziladi; manfiy qoldiq mumkin |
| P4 | Tranzaksiya yo‘q | `DELETE` va ko‘p `INSERT` alohida bajariladi; xatoda yarim holat qoladi |
| P5 | Qayta hisoblash atomik emas | Eski rasxod o‘chirilgan, yangisi yozilmagan holat bo‘lishi mumkin |
| P6 | Hisobotda deklaratsiya yo‘q | `expense-report` faqat material/mahsulot/gramm beradi (`1533-1612`) |
| P7 | Dalolatnoma deklaratsiyani qo‘lda tanlaydi | Eng yangi kirim default (`FE/lib/screens/dalolatnoma_screen.dart:64-69`, `254-280`) |
| P8 | Runtime DDL | `/api/setup-materials` jadval yaratadi (`BE/lib/server.dart:1047-1109`); migratsiya emas |
| P9 | Qoldiq faqat material kesimida | `raw-materials-catalog` `total_income - total_expense` beradi (`1113-1133`); deklaratsiya kesimida emas |
| P10 | Kirimni tahrirlash/o‘chirish tarixni buzadi | `PUT` faqat material umumiyini tekshiradi (`1253-1258`); `DELETE` hech narsani tekshirmaydi (`1280-1288`) |

### 1.3 Hisobot va UI bugungi holati

| Joy | Nima qiladi | Dalil |
|---|---|---|
| `GET /api/material-incomes` | Kirimlarni `income_date DESC, created_at DESC` tartibida beradi; qoldiq yo‘q | `BE/lib/server.dart:1164-1194` |
| `GET /api/raw-materials-catalog` | Material bo‘yicha `total_income`, `total_expense`, `balance` | `BE/lib/server.dart:1113-1133` |
| `GET /api/orders/:id/expense-report` | Material bo‘yicha guruhlaydi, mahsulot va gramm beradi; deklaratsiya yo‘q | `BE/lib/server.dart:1533-1612` |
| `GET /api/orders/:id/dalolatnoma-data` | Kategoriya bo‘yicha `material_expenses`ni jamlaydi; deklaratsiya yo‘q | `BE/lib/server.dart:1772-1840` |
| `GET /api/material-expenses` | Material bo‘yicha rasxodlar; `expense_date` qaytaradi | `BE/lib/server.dart:1407-1439` |
| Siryolar > Kirimlar | Deklaratsiya/ruxsatnoma/sana ko‘rsatiladi; qoldiq yo‘q | `FE/lib/screens/materials_screen.dart:365-409` |
| Siryolar > Katalog > material detail | Rasxodlarni buyurtma bo‘yicha jamlaydi | `FE/lib/screens/materials_screen.dart:430-492` |
| Buyurtma tarixi > rasxod | `ExpenseReportView` mahsulot qatorlarida faqat nom/barcode/gramm/kg | `FE/lib/widgets/expense_report_view.dart:190-265` |
| Buyurtma yuklashdan keyin | `calculate-expenses` chaqiriladi, keyin report olinadi | `FE/lib/screens/order_screen.dart:247-262` |
| Dalolatnoma | Har material uchun kirimlar ro‘yxati va bitta tanlov | `FE/lib/screens/dalolatnoma_screen.dart:54-69`, `230-280` |
| Combined documents | Xuddi shu qo‘lda tanlov | `FE/lib/screens/combined_documents_screen.dart:60-77`, `339-385` |
| API client | `getMaterialIncomes`, `getOrderExpenseReport`, `calculateOrderExpensesWithDate` | `FE/lib/services/api_service.dart:291-326`, `345-362` |

### 1.4 Jonli ma’lumot haqida (tekshirilmagan)

- Avvalgi tekshiruvda `GET /api/material-incomes` 51 yozuv qaytargan va barchasida `permit_number` `null` bo‘lgan. Bu hujjat yozilayotganda qayta tekshirilmadi — **TAXMIN**, branch’da tasdiqlanishi kerak.
- Foydalanuvchi bergan eski hajm: **59 buyurtma / 18 520 rasxod qatori**. Mustaqil tekshirilmagan — **TAXMIN**. Backfill rejasi shu raqamga asoslangan, lekin dry-run haqiqiy sonlarni chiqaradi.

### 1.5 Hozirgi ulanish va tranzaksiya imkoniyati

- Hozir backend bitta statik `Connection` ishlatadi, pool yo‘q (`BE/lib/database/connection.dart:5-61`).
- `postgres` paketi versiyasi `3.4.8` (`BE/pubspec.lock:180-187`). Bu versiyada `Connection.runTx` mavjud (paket manbasi: `postgres-3.4.8/lib/src/v3/connection.dart:517`).
- **Muhim:** `getConnection()` har chaqiruvda `SELECT 1` health-check qiladi (`connection.dart:14`). Aktiv `runTx` paytida bu so‘rov paket tomonidan rad etiladi (`postgres-3.4.8/lib/src/v3/connection.dart:114-116`); `getConnection()` xatoni catch qilib `_connection=null` qiladi va yangi ulanish ochadi (`connection.dart:16-20,46`). Shu sababli `calculate-expenses` uchun umumiy statik ulanish ishlatilmaydi: har hisoblash alohida `Connection.open()`da bajariladi va `finally`da yopiladi (3.6).

---

## 2. Maqsad modeli

### 2.1 Biznes qoidalari

| # | Qoida | Izoh |
|---|---|---|
| R1 | Har bir kirim loti — `material_incomes.id`; uning identifikatsiyasi `doc_number` + `permit_number` + `netto_kg` + `income_date` | `doc_number` yagona bo‘lishi shart emas; bog‘lanish har doim `id` orqali |
| R2 | Rasxod ehtiyoji = buyurtma qatori miqdori × `grams_per_unit` | Mahsulot topilmagan (`found=false`) yoki miqdor 0 bo‘lsa, ehtiyoj yo‘q |
| R3 | FIFO: eng eski `income_date`li kirimdan boshlanadi | Tartib: `income_date ASC, created_at ASC, id ASC`; `income_date` null lotlar FIFO’ga kirmaydi |
| R4 | Faqat `income_date <= buyurtma sanasi` bo‘lgan kirimlar ishlatiladi | Buyurtma sanasi — `orders.order_date`, null bo‘lsa `orders.created_at`; ikkalasi null bo‘lsa hisoblash 400 `ORDER_DATE_MISSING` bilan to‘xtaydi |
| R5 | Bitta rasxod bir nechta kirimga bo‘linishi mumkin | Har bo‘lak alohida allocation qatori |
| R6 | Har bir kirim bo‘yicha allocation yig‘indisi `netto_kg`dan oshmaydi | Aniq milligrammda tekshiriladi |
| R7 | Kirim yetmasa **hech narsa yozilmaydi** | Tranzaksiya rollback; eski holat saqlanadi; barcha kamomadlar ro‘yxati qaytadi |
| R8 | Qayta hisoblash eski rasxod va allocation’larni birga o‘chiradi | Bitta tranzaksiyada; keyin yangi to‘liq to‘plam yoziladi |
| R9 | Miqdorlar butun milligrammda hisoblanadi | DB’da `BIGINT quantity_mg`; UI’da kg (3 yoki 6 xona) |
| R10 | Har bir allocation qatori qaysi buyurtma/mahsulot rasxodiga tegishli ekanini biladi | `expense_id` orqali |

### 2.2 Nega alohida jadval?

Bitta `material_expenses` qatori bir nechta kirimdan olinishi mumkin. Agar `material_income_id`ni to‘g‘ridan-to‘g‘ri `material_expenses`ga qo‘shsak, bitta rasxodni bir nechta kirimga bo‘lib bo‘lmaydi. Shuning uchun ko‘p-ko‘pga bog‘lanish kerak:

```
material_expenses 1 ─── N material_expense_allocations N ─── 1 material_incomes
```

### 2.3 Yangi jadval

```sql
CREATE TABLE IF NOT EXISTS material_expense_allocations (
  id                  SERIAL PRIMARY KEY,
  expense_id          INTEGER NOT NULL
                        REFERENCES material_expenses(id) ON DELETE CASCADE,
  material_income_id  INTEGER NOT NULL
                        REFERENCES material_incomes(id) ON DELETE RESTRICT,
  quantity_mg         BIGINT NOT NULL CHECK (quantity_mg > 0),
  created_at          TIMESTAMP NOT NULL DEFAULT NOW()
);
```

Nega `quantity_mg BIGINT`:

- `material_incomes.netto_kg` `DECIMAL(12,3)` — 1 mg = 0.000001 kg, ya’ni 3 xonali kg qiymati har doim butun milligrammga aylanadi.
- `product_materials.grams_per_unit` `DECIMAL(10,3)` gramm — 0.001 g = 1 mg, ya’ni butun milligramm.
- `quantity_kg = qty × grams_per_unit / 1000` ko‘paytmasi ham butun milligramm bo‘ladi.
- `double` bilan hisoblashda yaxlitlash xatosi va qoldiqning “yo‘qolishi” oldini olinadi.
- Hisobotda kg kerak bo‘lsa, `quantity_mg / 1000000.0` yoki formatlangan satr ishlatiladi.

**Muhim:** mavjud `material_expenses.quantity_kg` `DECIMAL(12,3)`. Yangi rasxodlarda milligramm aniqligini saqlash uchun uni `DECIMAL(15,6)`ga kengaytirish taklif qilinadi (migratsiyada). Bu mavjud qiymatlarni buzmaydi, faqat aniqlikni oshiradi.

**Ixtiyoriy mustahkamlash:** DB darajasida allocation materiali expense materialiga mosligini majburiy qilish uchun `material_expense_allocations`ga `raw_material_id` qo‘shib, `(expense_id, raw_material_id)` va `(material_income_id, raw_material_id)` composite FK’lar qilish mumkin. v1 uchun bu shart emas: allocator va 6.6-verification query buni ta’minlaydi. **TAXMIN** — keyingi bosqichda ko‘rib chiqiladi.

### 2.4 Raqamlangan migratsiya

**Fayl:** `BE/migrations/015_material_expense_allocations.sql`

Uslub mavjud migratsiyalarga mos: raqamlangan fayl, `BEGIN/COMMIT`, idempotent (`IF NOT EXISTS`), izohlar bilan (`BE/migrations/001_warehouse_types_and_regime51.sql:14`, `BE/migrations/008_module_corrections.sql:6-19`, `BE/migrations/014_hr_payroll_v2.sql:1-16`). Migratsiya `PROJECT.md:116-120` dagi usulda qo‘llanadi.

```sql
-- ============================================================
-- 015: Rasxodni deklaratsiya (kirim) lotlariga FIFO taqsimlash
-- ============================================================
-- Maqsad:
--   • material_expense_allocations jadvalini qo'shish
--   • material_expenses / material_incomes / product_materials
--     bo'yicha mavjud schema driftni yopish
--   • FIFO va qoldiq hisoblari uchun indekslar
--
-- IDEMPOTENT: bir necha marta ishga tushirsa ham xato bermaydi.
-- Runtime CREATE TABLE o'rnini bosadi; server boot'ida DDL yo'q.
-- ============================================================

BEGIN;

-- Barcha jadvallar public sxemada (fh emas)
SET LOCAL search_path TO public;

-- ------------------------------------------------------------
-- 0) Old shart: legacy orders jadvali mavjud bo'lishi kerak
-- ------------------------------------------------------------
DO $$
BEGIN
  IF to_regclass('public.orders') IS NULL THEN
    RAISE EXCEPTION
      'public.orders topilmadi. Avval legacy setup bajarilishi kerak.';
  END IF;
END $$;

-- ------------------------------------------------------------
-- 1) Baza jadvallar (yangi bazada ham ishlashi uchun)
--    Mavjud jadvallarga tegmaydi; faqat yo'q bo'lsa yaratadi.
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS raw_materials (
  id          SERIAL PRIMARY KEY,
  name        VARCHAR(200) NOT NULL,
  code        VARCHAR(100),
  unit        VARCHAR(20) DEFAULT 'kg',
  created_at  TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS material_incomes (
  id               SERIAL PRIMARY KEY,
  raw_material_id  INTEGER REFERENCES raw_materials(id) ON DELETE CASCADE,
  netto_kg         DECIMAL(12,3) NOT NULL,
  brutto_kg        DECIMAL(12,3),
  doc_number       VARCHAR(100),
  permit_number    TEXT,
  income_date      DATE DEFAULT CURRENT_DATE,
  created_at       TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS product_materials (
  id               SERIAL PRIMARY KEY,
  product_barcode  VARCHAR(20) NOT NULL,
  raw_material_id  INTEGER REFERENCES raw_materials(id) ON DELETE CASCADE,
  grams_per_unit   DECIMAL(10,3) NOT NULL,
  is_active        BOOLEAN NOT NULL DEFAULT true,
  active_from      DATE,
  UNIQUE(product_barcode, raw_material_id)
);

CREATE TABLE IF NOT EXISTS material_expenses (
  id               SERIAL PRIMARY KEY,
  raw_material_id  INTEGER REFERENCES raw_materials(id) ON DELETE CASCADE,
  order_id         INTEGER REFERENCES orders(id) ON DELETE CASCADE,
  product_barcode  VARCHAR(20),
  quantity_kg      DECIMAL(15,6) NOT NULL,
  expense_date     DATE,
  created_at       TIMESTAMP DEFAULT NOW()
);

-- ------------------------------------------------------------
-- 2) Mavjud bazadagi schema driftni yopish
-- ------------------------------------------------------------
ALTER TABLE material_incomes
  ADD COLUMN IF NOT EXISTS permit_number TEXT;

ALTER TABLE product_materials
  ADD COLUMN IF NOT EXISTS is_active BOOLEAN NOT NULL DEFAULT true;

ALTER TABLE product_materials
  ADD COLUMN IF NOT EXISTS active_from DATE;

ALTER TABLE material_expenses
  ADD COLUMN IF NOT EXISTS expense_date DATE;

-- 12,3 -> 15,6: mavjud qiymatlar aniq o'tadi, yangi rasxodlar mg aniqligida
ALTER TABLE material_expenses
  ALTER COLUMN quantity_kg TYPE DECIMAL(15,6);

-- ------------------------------------------------------------
-- 3) Allocation jadvali
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS material_expense_allocations (
  id                  SERIAL PRIMARY KEY,
  expense_id          INTEGER NOT NULL
                        REFERENCES material_expenses(id) ON DELETE CASCADE,
  material_income_id  INTEGER NOT NULL
                        REFERENCES material_incomes(id) ON DELETE RESTRICT,
  quantity_mg         BIGINT NOT NULL CHECK (quantity_mg > 0),
  created_at          TIMESTAMP NOT NULL DEFAULT NOW()
);

-- Bir rasxod bir kirimdan faqat bitta bo'lak olishi mumkin.
-- (FIFO bir o'tishda har lotdan bir marta oladi.)
CREATE UNIQUE INDEX IF NOT EXISTS uq_mea_expense_income
  ON material_expense_allocations(expense_id, material_income_id);

CREATE INDEX IF NOT EXISTS idx_mea_material_income
  ON material_expense_allocations(material_income_id);

-- FIFO uchun: material + sana + yaratilish tartibi
CREATE INDEX IF NOT EXISTS idx_material_incomes_fifo
  ON material_incomes(raw_material_id, income_date, created_at, id);

-- Qayta hisoblash / hisobot uchun
CREATE INDEX IF NOT EXISTS idx_material_expenses_order
  ON material_expenses(order_id);

COMMIT;
```

**Qo‘llash:** `psql "$env:DATABASE_URL" -f migrations/015_material_expense_allocations.sql` yoki mavjud `tool/migrate_*.dart` uslubidagi runner orqali. Runner bo‘lsa, fayl nomi `tool/migrate_015.dart` bo‘ladi va u SQL faylni o‘qiydi.

**Eslatmalar:**

- `CREATE TABLE IF NOT EXISTS` bloklari yangi bazada ham ishlashi uchun qo‘shildi. Mavjud bazada ular no-op.
- **Setup’ga qaramlik:** 015 `public.orders` mavjudligini talab qiladi (184-190); `orders`ni o‘zi yaratmaydi. Yangi bazada avval `setup-materials` yoki legacy setup bajarilishi shart; aks holda migratsiya `RAISE EXCEPTION` bilan to‘xtaydi.
- `ALTER COLUMN quantity_kg TYPE DECIMAL(15,6)` katta jadvalda qisqa `ACCESS EXCLUSIVE` lock oladi. 18 520 qator uchun bu odatda tez, lekin baribir past trafik oynasida bajarilishi kerak.
- Agar jonli bazada `expense_date` allaqachon `TIMESTAMP` bo‘lsa, `ADD COLUMN IF NOT EXISTS DATE` hech narsa qilmaydi; kod date sifatida ishlatishda davom etadi. Bu holat branch’da `information_schema.columns` orqali tekshiriladi — **TAXMIN**.
- `material_expense_allocations.material_income_id` uchun `ON DELETE RESTRICT` ataylab: tarixi bor deklaratsiyani tasodifan o‘chirish mumkin bo‘lmasin. Buning oqibati — xom ashyo/deklaratsiya o‘chirish endpointlari 409 qaytarishi kerak (4.5-bo‘lim).

### 2.5 Runtime `CREATE TABLE`dan voz kechish

Hozir `/api/setup-materials` (`BE/lib/server.dart:1047-1109`) jadvallarni runtime’da yaratadi. Uning prodda qachon va necha marta chaqirilgani aniq emas — **TAXMIN**. Bu dizayn bilan:

1. Sxema manbasi — `migrations/015_...sql`.
2. `/api/setup-materials` keyingi bosqichda DDL qilmaydi; 410 yoki “migratsiya ishlatilsin” javobini qaytaradi.
3. Server boot’idagi boshqa `ALTER TABLE`/`CREATE TABLE` chaqiruvlari ham asta-sekin migratsiyalarga ko‘chiriladi (bu vazifa doirasida faqat siryo jadvallari).
4. Yangi muhitni ko‘tarish tartibi: legacy setup → `migrations/001..015` → server.

Bu “runtime DDL” muammosini takrorlamaslik uchun muhim: hozirgi `setup-materials` idempotent bo‘lsa ham, sxema versiyalari va audit izi yo‘q.

---

## 2A. Qaror o‘zgaruvchisi: deklaratsiyani mahsulotga biriktirish (Variant A / Variant B)

**Holat:** tanlanmagan. Quyidagi ikkala variant ham “yakuniy” emas; hech biri hujjatning boshqa qismlarida yakuniy qoida sifatida qabul qilinmaydi. Tanlovni Albert/biznes qiladi. Tanlovgacha implementatsiya 015 va Variant A ga tayangan holda boshlanishi mumkin, lekin B tanlansa 2A.2 dagi qo‘shimcha qadamlar majburiy.

### 2A.1 Variant A — xom ashyo bo‘yicha FIFO (hozirgi)

- Har bir `material_incomes` loti faqat `raw_material_id` bo‘yicha guruhlanadi.
- FIFO: `income_date ASC, created_at ASC, id ASC`; cutoff `income_date <= buyurtma sanasi`.
- Bitta lot bir nechta mahsulot ehtiyojiga bo‘linishi mumkin; bog‘lanish `material_expense_allocations.expense_id` orqali.
- `permit_number` faqat ko‘rsatiladi; tanlovga ta’sir qilmaydi.
- Jadval: qo‘shimcha jadval yo‘q; 2.3 dagi `material_expense_allocations` yetarli.
- SQL (3.2): lotlar `WHERE i.raw_material_id = $1 AND i.income_date IS NOT NULL AND i.income_date <= $2::date ORDER BY i.id ASC FOR UPDATE` bilan qulflanadi; FIFO tartibi Dartda.
- Allocator: 3.1–3.4 mantiqan o‘zgarishsiz (3.4 dagi alohida ulanish bundan mustasno).
- UI: Siryolar’da lot qoldiqlari; buyurtma rasxodida deklaratsiya raqamlari. Mahsulot–lot biriktirish ekrani yo‘q.
- Testlar: T1–T18 (3.8); FIFO, cutoff, rollback, null sanalar, parallel hisoblash.

### 2A.2 Variant B — kirim aniq mahsulotlarga biriktiriladi

- Yangi jadval `material_income_products` lotni bir yoki bir nechta `product_barcode`ga bog‘laydi.
- Allocator faqat shu mahsulot uchun biriktirilgan lotlarni ko‘radi: `EXISTS (...)`.
- Bir lot bir nechta mahsulotga biriktirilishi mumkin (M:N); umumiy allocation baribir `netto_kg`dan oshmaydi.
- Biriktirilmagan lot hech qaysi mahsulotga ishlatilmaydi; u “unmapped” ro‘yxatiga tushadi.
- `permit_number` baribir FIFO tanloviga ta’sir qilmaydi; faqat ko‘rsatiladi.

**Jadval:**

```sql
CREATE TABLE IF NOT EXISTS material_income_products (
  id                  SERIAL PRIMARY KEY,
  material_income_id  INTEGER NOT NULL
                        REFERENCES material_incomes(id) ON DELETE CASCADE,
  product_barcode     VARCHAR(20) NOT NULL,
  created_at          TIMESTAMP NOT NULL DEFAULT NOW(),
  UNIQUE (material_income_id, product_barcode)
);

CREATE INDEX IF NOT EXISTS idx_mip_product_income
  ON material_income_products(product_barcode, material_income_id);
```

**Allocator o‘zgarishi:**

1. Ehtiyoj endi `(product_barcode, raw_material_id)` kesimida yig‘iladi; `materialTotals` o‘rniga `productMaterialTotals`.
2. Har bir juftlik uchun lotlar:
```sql
SELECT i.id
FROM material_incomes i
WHERE i.raw_material_id = $1
  AND i.income_date IS NOT NULL
  AND i.income_date <= $2::date
  AND EXISTS (
    SELECT 1 FROM material_income_products mip
    WHERE mip.material_income_id = i.id
      AND mip.product_barcode = $3
  )
ORDER BY i.id ASC
FOR UPDATE;
```
3. Qulfdan keyin qoldiqlar o‘qiladi va Dartda FIFO (`income_date, created_at, id`) saralanadi. Bir nechta `(barcode, material)` juftligi bo‘lsa, qulflash bitta so‘rovda `ORDER BY i.id ASC` bilan bajariladi (3.6 bilan bir xil global tartib).
4. `allocateFifo`ga `productBarcode` yoki oldindan filtrlangan lotlar beriladi; lot boshqa mahsulotga sarflanmaydi.
5. Kamomad sabablari: `NO_MAPPED_INCOME` (mahsulotga biriktirilgan lot yo‘q), `INSUFFICIENT_BALANCE`, `INCOME_DATE_NULL`.
6. `material_expense_allocations` sxemasi o‘zgarmaydi; eligibility alohida jadvalda.

**Muhim:** B da lotlar `material_incomes` bo‘yicha umumiy qoldiqni saqlaydi. Bir lot A va B mahsulotiga biriktirilgan bo‘lsa, A sarflagan mg B uchun ham kamayadi. Shu sababli qoldiq har doim `material_expense_allocations` yig‘indisidan hisoblanadi, `material_income_products`dan emas.

**UI farqi:**
- Kirim kartasida “Mahsulotlar” multi-select; tanlangan barcodelar `material_income_products`ga yoziladi.
- Biriktirilmagan kirimlar uchun qizil banner: “Mahsulotga biriktirilmagan: N”.
- Buyurtma kamomadida `NO_MAPPED_INCOME` alohida ko‘rsatiladi.
- Siryolar’dagi lot qoldig‘i o‘zgarmaydi; faqat “kim ishlatishi mumkin” filtri qo‘shiladi.

**API (B tanlansa):**
- `GET /api/material-incomes/<id>/products` — biriktirilgan barcodelar.
- `PUT /api/material-incomes/<id>/products` — `{ "product_barcodes": [...] }`; to‘liq almashtiradi.
- Agar biriktirish olib tashlanayotgan lotda shu mahsulot uchun allocation mavjud bo‘lsa — `409 INCOME_PRODUCT_HAS_ALLOCATIONS`.
- Yangi kirimda kamida bitta mahsulot talab qilinishi mumkin; legacy kirimlar uchun mapping yo‘qligi ruxsat va “unmapped” belgisi. Bu biznes qoidasi — **TAXMIN**.
- `product_barcode` uchun `products` jadvaliga FK qo‘yilmaydi (mavjud `product_materials` ham shunday); barcode API’da validatsiya qilinadi. Bu sxema tekshiruvi — **TAXMIN**.

**Testlar (B):**

| # | Senariy | Kutilgan natija |
|---|---|---|
| B1 | Lot faqat A mahsulotiga biriktirilgan; B talab qiladi | B uchun `NO_MAPPED_INCOME`; lot sarflanmaydi |
| B2 | Lot A va B ga biriktirilgan; A 60 kg, B 40 kg | Ikkala allocation yig‘indisi 100 kg; qoldiq manfiy emas |
| B3 | Lot biriktirilmagan | FIFO’ga kirmaydi; “unmapped” ro‘yxatida |
| B4 | Allocation bor lotdan mahsulot biriktirishni olib tashlash | 409; allocation saqlanadi |
| B5 | Ikki parallel hisoblash bir lotdan | `FOR UPDATE` navbat; overspend yo‘q |
| B6 | Legacy unmapped qatorlar | Backfill dry-run’da ro‘yxat; silent fallback yo‘q |
| B7 | Bir lotga bir xil barcode ikki marta | `UNIQUE` rad etadi |

**B tanlansa qo‘shiladigan 4–5 qadam (7.1 ga):**

| # | Qadam | Fayl(lar) | Natija |
|---|---|---|---|
| 14 | `016_material_income_products.sql` | `BE/migrations/016_material_income_products.sql` | Jadval/indexlar; branch’da test |
| 15 | Mapping API + validatsiya | `BE/lib/server.dart` | GET/PUT; 409 qoidalari |
| 16 | Allocator B | `BE/lib/services/fifo_allocator.dart`, `BE/lib/server.dart` | `(product_barcode, raw_material_id)` FIFO; `NO_MAPPED_INCOME` |
| 17 | UI mapping | `FE/lib/screens/materials_screen.dart`, `FE/lib/screens/income_usage_screen.dart` | Multi-select; unmapped banner |
| 18 | Mapping backfill + testlar | `BE/tool/backfill_expense_allocations.dart`, testlar | B1–B7; legacy ro‘yxati |

**Tanlov qoidasi:** 2A.1 va 2A.2 dan biri tanlanmaguncha 7.2dagi B talabi majburiy emas; 015 va 3.x bo‘limlari Variant A bo‘yicha yozilgan. B tanlansa, 3.3/3.4/3.6 va 6.2/6.5 mos ravishda yangilanadi.

---

## 3. Allocator va `calculate-expenses`

### 3.1 Sof funksiya

**Fayl (taklif):** `BE/lib/services/fifo_allocator.dart`

```dart
class IncomeLot {
  final int id;
  final String? docNumber;
  final String? permitNumber;
  final DateTime incomeDate;
  final int nettoMg;
  final int alreadyAllocatedMg;
  int get availableMg => nettoMg - alreadyAllocatedMg;
}

class AllocationChunk {
  final int incomeId;
  final int quantityMg;
}

class FifoPlan {
  final List<AllocationChunk> chunks;
  final int allocatedMg;
  final int missingMg;
  bool get isComplete => missingMg == 0;
}

/// Sof funksiya: DB, tarmoq, vaqtga bog'liq emas.
/// Kirimlar oldindan FIFO tartibida beriladi.
FifoPlan allocateFifo({
  required List<IncomeLot> lots,
  required int requiredMg,
}) {
  var remaining = requiredMg;
  final chunks = <AllocationChunk>[];

  for (final lot in lots) {
    if (remaining == 0) break;
    final available = lot.availableMg;
    if (available <= 0) continue;

    final take = remaining < available ? remaining : available;
    chunks.add(AllocationChunk(incomeId: lot.id, quantityMg: take));
    remaining -= take;
  }

  return FifoPlan(
    chunks: chunks,
    allocatedMg: requiredMg - remaining,
    missingMg: remaining,
  );
}
```

Funktion **hech qanday I/O qilmaydi**, shuning uchun unit testlar oson va deterministik.

### 3.2 Milligrammga aniq o‘tish

Dart’da `double` ishlatmaslik uchun konversiyani PostgreSQL’ning o‘zi qiladi:

```sql
-- 1) Lotlarni deterministik tartibda qulflash (deadlock oldini olish)
SELECT i.id
FROM material_incomes i
WHERE i.raw_material_id = $1
  AND i.income_date IS NOT NULL
  AND i.income_date <= $2::date
ORDER BY i.id ASC
FOR UPDATE;

-- 2) Qulflangan lotlarning qoldig'ini o'qish; FIFO saralash Dartda
SELECT
  i.id,
  i.doc_number,
  i.permit_number,
  i.income_date,
  (i.netto_kg * 1000000)::bigint AS netto_mg,
  COALESCE((
    SELECT SUM(a.quantity_mg)
    FROM material_expense_allocations a
    WHERE a.material_income_id = i.id
  ), 0)::bigint AS allocated_mg
FROM material_incomes i
WHERE i.raw_material_id = $1
  AND i.income_date IS NOT NULL
  AND i.income_date <= $2::date
ORDER BY i.income_date ASC, i.created_at ASC, i.id ASC;
```

**Qulf tartibi:** birinchi so‘rov lotlarni doim `id ASC` bo‘yicha qulflaydi; ikkinchi so‘rov faqat o‘qiydi va FIFO uchun `income_date, created_at, id` bo‘yicha saralaydi. `income_date IS NULL` lotlar hech qachon FIFO’ga kirmaydi. `FOR UPDATE` bilan correlated subquery ishlatilmaydi; qulf va o‘qish ajratilgani uchun PostgreSQL versiyasiga bog‘liq cheklov ham yo‘q.

`grams_per_unit` ham:

```sql
SELECT
  pm.raw_material_id,
  r.name AS material_name,
  (pm.grams_per_unit * 1000)::bigint AS mg_per_unit
FROM product_materials pm
JOIN raw_materials r ON r.id = pm.raw_material_id
WHERE pm.product_barcode = $1
  AND pm.is_active = true
  AND (pm.active_from IS NULL OR pm.active_from <= $2::date)
ORDER BY pm.raw_material_id;
```

Keyin Dart’da:

```dart
requiredMg = qty * mgPerUnit; // ikkalasi ham int
```

Bu yerda `qty` — butun dona, `mgPerUnit` — butun milligramm. Natija aniq.

### 3.3 Ehtiyojni yig‘ish

Bitta buyurtmada bir xil xom ashyo bir nechta mahsulotda ishlatilishi mumkin. Shuning uchun avval **material kesimida jami ehtiyoj** hisoblanadi, keyin har bir mahsulot qatori uchun alohida rasxod yoziladi.

SQL (bitta so‘rovda mahsulot va material kesimi):

```sql
SELECT
  oi.barcode,
  pm.raw_material_id,
  r.name AS material_name,
  oi.qty,
  (pm.grams_per_unit * 1000)::bigint AS mg_per_unit,
  (oi.qty * (pm.grams_per_unit * 1000))::bigint AS required_mg
FROM (
  SELECT barcode, SUM(quantity)::int AS qty
  FROM order_items
  WHERE order_id = $1
    AND found = true
    AND quantity > 0
  GROUP BY barcode
) oi
JOIN product_materials pm ON pm.product_barcode = oi.barcode
JOIN raw_materials r ON r.id = pm.raw_material_id
WHERE pm.is_active = true
  AND (pm.active_from IS NULL OR pm.active_from <= $2::date)
ORDER BY oi.barcode, pm.raw_material_id;
```

Eslatma: `order_items`da bir xil barcode bir nechta qatorda bo‘lsa, `SUM` bilan birlashtiriladi. Bu hozirgi `calculate-expenses`ning har qatorni alohida hisoblashidan farq qiladi, lekin aniqroq va deterministik. **TAXMIN:** eski ma’lumotlarda dublikat barcode bormi — dry-run tekshiradi.

### 3.4 To‘liq algoritm (pseudocode)

```text
calculate(orderId, expenseDate):
  conn = openCalculationConnection()   -- DATABASE_URL, alohida Connection
  try:
    conn.runTx:
      order = SELECT order_date, created_at FROM orders
              WHERE id = orderId FOR UPDATE
      if order == null: 404

      orderDate = date(order.order_date ?? order.created_at)
      if orderDate == null:
        THROW OrderDateMissing("Buyurtma sanasi yo'q")  -- 400

      expenseDate = body.expense_date ?? orderDate

      needs = SELECT ... (3.3) -- mahsulot/material kesimi
      materialTotals = aggregate needs by raw_material_id

      shortages = []
      plans = {}

      materialIds = sorted(materialTotals.keys)
      -- barcha kerakli lotlarni bitta so'rovda, global id ASC tartibida qulflash
      lock ids = SELECT i.id FROM material_incomes i
                 WHERE i.raw_material_id = ANY(materialIds)
                   AND i.income_date IS NOT NULL
                   AND i.income_date <= orderDate
                 ORDER BY i.id ASC
                 FOR UPDATE

      -- qulflardan keyin eski qatorlarni o'chirish (tartib: orders -> incomes -> expenses)
      DELETE allocations for this order's expenses
      DELETE material_expenses WHERE order_id = orderId

      for materialId in materialIds:
        lots = SELECT ... (3.2) -- qulfdan keyin, FIFO tartibida
        plan = allocateFifo(lots, materialTotals[materialId].requiredMg)
        if not plan.isComplete:
          shortages.add({
            materialId, materialName,
            requiredMg, availableMg, missingMg,
            eligibleLots: lots with available > 0,
            reason: ...
          })
        else:
          plans[materialId] = plan

      if shortages.isNotEmpty:
        THROW InsufficientMaterial(shortages) -- runTx rollback

      queues = plans -> per-material queue of chunks
      for need in needs sorted by (raw_material_id, barcode):
        expenseId = INSERT material_expenses (... quantity_kg = mg/1e6 ...)
                      RETURNING id
        remaining = need.requiredMg
        while remaining > 0:
          chunk = queues[materialId].take(remaining)
          INSERT material_expense_allocations
            (expense_id, material_income_id, quantity_mg)
          remaining -= chunk.takenMg

      return {expense_records, allocation_records, total_allocated_kg}
  finally:
    conn.close()
```

Amaliy eslatma: request body tranzaksiya boshlanishidan oldin bir marta o‘qiladi; `runTx` ichida `request.readAsString()` chaqirilmaydi.

Muhim nuqta: **kamomad aniqlanganda hech qanday `INSERT` qilinmaydi.** Hamma materiallar uchun reja tuzilib, kamomadlar to‘liq yig‘ilgach, agar kamomad bo‘lsa tranzaksiya throw bilan rollback bo‘ladi. Eski rasxodlar ham, allocation’lar ham o‘z holida qoladi.

### 3.5 `calculate-expenses`ning yangi kontrakti

**Endpoint:** `POST /api/orders/<id>/calculate-expenses`

Request:

```json
{
  "expense_date": "2025-02-01"
}
```

- `expense_date` ixtiyoriy. Berilmasa — buyurtma sanasi.
- FIFO cutoff **har doim buyurtma sanasi** (`orders.order_date`, null bo‘lsa `created_at`). `expense_date` faqat hujjat sanasi sifatida saqlanadi. Q1 tasdiqlangan.
- Agar `orders.order_date` ham, `created_at` ham null bo‘lsa — **400 `ORDER_DATE_MISSING`**, xabar “Buyurtma sanasi yo‘q”. Taxmin qilib davom etilmaydi; hech qanday expense/allocation yozilmaydi.

Sana yo‘q (400):

```json
{
  "error": "Buyurtma sanasi yo'q",
  "code": "ORDER_DATE_MISSING",
  "details": {}
}
```

Muvaffaqiyatli javob (200):

```json
{
  "message": "Rasxod hisoblandi",
  "expense_records": 12,
  "allocation_records": 18,
  "total_allocated_kg": 123.456
}
```

Kamomad (409):

```json
{
  "error": "Xom ashyo yetarli emas",
  "code": "INSUFFICIENT_MATERIAL",
  "shortages": [
    {
      "raw_material_id": 5,
      "material_name": "Limon efir moyi",
      "required_kg": 12.345,
      "available_kg": 10.000,
      "missing_kg": 2.345,
      "reason": "INSUFFICIENT_BALANCE",
      "eligible_incomes": [
        {
          "id": 41,
          "doc_number": "DEK-2025-001",
          "permit_number": null,
          "income_date": "2025-01-10",
          "available_kg": 10.000
        }
      ]
    }
  ]
}
```

`reason` qiymatlari:
- `NO_INCOME` — material bo‘yicha umuman kirim yo‘q;
- `INCOME_AFTER_ORDER_DATE` — kirim bor, lekin hammasi buyurtma sanasidan keyin;
- `INCOME_DATE_NULL` — kirim bor, lekin `income_date` yo‘q; FIFO’ga kirmaydi;
- `NO_MAPPED_INCOME` — Variant B da mahsulotga biriktirilgan lot yo‘q;
- `INSUFFICIENT_BALANCE` — mos kirimlar bor, lekin qoldiq yetmaydi.

Bu javob UI’da aniq jadval ko‘rinishida chiqariladi (5.5).

### 3.6 Concurrency va ulanish

**Asosiy qaror:** `calculate-expenses` tranzaksiyasi umumiy statik `DatabaseConnection.getConnection()` orqali emas, balki **har bir hisoblash uchun alohida `Connection.open()`** orqali bajariladi va `finally`da yopiladi.

Sabab: `getConnection()` har chaqiruvda `SELECT 1` health-check qiladi (`BE/lib/database/connection.dart:14`). Aktiv `runTx` paytida `postgres` paketi bu so‘rovni “inside runTx” deb rad etadi (`postgres-3.4.8/lib/src/v3/connection.dart:114-116`); `getConnection()` esa xatoni catch qilib `_connection=null` qiladi va yangi ulanish ochadi (`connection.dart:16-20,46`). Natijada “bitta ulanish” navbati buziladi, eski ulanish tashlab yuboriladi va ikkinchi so‘rov parallel ketishi mumkin. Shuning uchun bu endpoint statik ulanishdan foydalanmaydi.

**Ulanish ochish:** `connection.dart:24-57` dagi `DATABASE_URL` parsingini qayta ishlatadigan yordamchi:

```dart
Future<Connection> openCalculationConnection() async {
  final env = DotEnv()..load();
  String? url = Platform.environment['DATABASE_URL'];
  if (url == null || url.isEmpty) {
    url = env['DATABASE_URL'];
  }
  if (url == null || url.isEmpty) {
    throw Exception('DATABASE_URL environment variable not set');
  }
  final uri = Uri.parse(url);
  final userInfo = uri.userInfo.split(':');
  return Connection.open(
    Endpoint(
      host: uri.host,
      port: uri.hasPort ? uri.port : 5432,
      database: uri.path.substring(1),
      username: userInfo.isNotEmpty ? userInfo[0] : null,
      password: userInfo.length > 1 ? userInfo.sublist(1).join(':') : null,
    ),
    settings: ConnectionSettings(sslMode: SslMode.require),
  );
}
```

```dart
final conn = await openCalculationConnection();
try {
  await conn.runTx((tx) async {
    // butun hisoblash shu tranzaksiyada
  });
} finally {
  await conn.close();
}
```

**Qulf tartibi (deadlock oldini olish):**

1. **Buyurtma qulfi:** tranzaksiya boshida `SELECT ... FROM orders WHERE id=$1 FOR UPDATE`. Bir buyurtma uchun ikki parallel qayta hisoblash navbatga tushadi.
2. **Kirim qatorlari qulfi:** barcha kerakli `material_incomes` qatorlari **bitta so‘rovda** `WHERE i.raw_material_id = ANY($1)` va `ORDER BY i.id ASC` bilan `FOR UPDATE` qilinadi. Bu qulf tartibi FIFO saralashidan (`income_date, created_at, id`) mustaqil; FIFO faqat qulflangandan keyin Dartda saralanadi.
3. **Global tartib:** `orders` → `material_incomes` (`id ASC`) → `material_expenses` (`id ASC`). Eski `material_expenses` qatorlari faqat kirim qulflaridan keyin o‘chiriladi (3.4). Barcha hisoblashlar shu tartibda qulflaydi, shuning uchun ikki parallel hisoblash bir xil kirim qatorlarida uchrashsa, biri ikkinchisini kutadi; deadlock tsikli hosil bo‘lmaydi.
4. **Bir vaqtda ikki hisoblash:** ikki xil buyurtma bir xil kirimdan foydalansa, ular `material_incomes` qatorlarida navbatlashadi; qoldiq ikki marta sarflanmaydi. Bir buyurtma uchun ikki hisoblash `orders` qatorida navbatlashadi.
5. **`income_date` null:** bunday lotlar qulflanmaydi va FIFO’ga kirmaydi; ular hech qanday allocation olmaydi.
6. **Backfill bilan to‘qnashuv:** backfill global advisory lock oladi va maintenance oynasida bajariladi (6-bo‘lim). Oddiy `calculate-expenses` bilan bir vaqtda ishlamasligi kerak.

### 3.7 Qayta hisoblash (recalculate)

- `DELETE FROM material_expense_allocations a USING material_expenses e WHERE a.expense_id=e.id AND e.order_id=$1;`
- `DELETE FROM material_expenses WHERE order_id=$1;`
- Keyin yangi to‘plam yoziladi.

`ON DELETE CASCADE` bo‘lgani uchun faqat `material_expenses`ni o‘chirish ham yetarli, lekin yuqoridagi aniq `DELETE` audit va test uchun tushunarliroq. Ikkalasi ham bitta tranzaksiyada va 3.4 tartibida bajariladi: avval `orders` va `material_incomes` qulflanadi, keyin eski qatorlar o‘chiriladi.

Natija idempotent: bir xil ma’lumot va bir xil sana bilan qayta hisoblash bir xil allocation’larni beradi. Buyurtma sanasi yoki kirimlar o‘zgargan bo‘lsa, FIFO taqsimoti qayta hisoblanadi — bu kutilgan xatti-harakat.

### 3.8 Test senariylari

| # | Senariy | Kutilgan natija |
|---|---|---|
| T1 | Bitta kirim 100 kg, ehtiyoj 40 kg | 1 allocation, 40 000 000 mg; qoldiq 60 kg |
| T2 | Bitta kirim 100 kg, ehtiyoj 140 kg | `missingMg=40 000 000`; hech narsa yozilmaydi |
| T3 | Ikki kirim: 50 kg (eski), 100 kg (yangi); ehtiyoj 70 kg | 50 kg eski + 20 kg yangi; 2 allocation |
| T4 | Eski kirim 100 kg, lekin `income_date > order_date`; yangi mos kirim 100 kg | Faqat mos kirim ishlatiladi |
| T5 | Birinchi kirim to‘liq sarflangan (qoldiq 0), ikkinchisi 50 kg; ehtiyoj 30 kg | Birinchi lot o‘tkazib yuboriladi, ikkinchidan 30 kg |
| T6 | Ikki material: biri yetarli, biri yetmaydi | Butun tranzaksiya rollback; ikkala material uchun ham yozuv yo‘q |
| T7 | Bir material ikki mahsulotda: 30 kg + 40 kg | Jami 70 kg material kesimida tekshiriladi; har mahsulotga alohida expense |
| T8 | 12 345 dona × 0,123 g | 1 518 435 mg (1.518435 kg), yaxlitlashsiz |
| T9 | Ikki kirim bir xil `income_date` | `created_at`, keyin `id` bo‘yicha barqaror tartib |
| T10 | Qayta hisoblash (bir xil ma’lumot) | Eski allocation’lar o‘chiriladi, yangilari bir xil; dublikat yo‘q |
| T11 | Ikki parallel buyurtma bir xil kirimdan (alohida Connection) | Row lock navbat; qoldiq manfiy emas; deadlock yo‘q |
| T12 | Eski rasxod bor, yangi hisoblashda kamomad | Eski rasxod va allocation’lar saqlanadi (rollback) |
| T13 | `income_date` null | Lot FIFO’ga kiritilmaydi; Siryolar’da “Sanasi yo‘q kirimlar: N” ko‘rinadi |
| T14 | `quantity=0` yoki `found=false` | Ehtiyojga kirmaydi; expense yozilmaydi |
| T15 | `product_materials` bo‘sh | Expense yozilmaydi, kamomad emas; `skipped_products`da ko‘rsatiladi |
| T16 | `orders.order_date` null, `created_at` bor | `created_at` cutoff sifatida ishlatiladi |
| T17 | `orders.order_date` va `created_at` ikkalasi null | 400 `ORDER_DATE_MISSING`; hech narsa yozilmaydi |
| T18 | Bir nechta `income_date` null kirim | FIFO’ga 0 ta kiradi; Siryolar’da aniq count ko‘rinadi |

Testlar sof funksiya uchun `BE/test/fifo_allocator_test.dart`, API uchun `BE/tool/test_material_allocations_api.dart`da bo‘ladi.

### 3.9 Chekka holatlar va qarorlar

| Holat | Qaror |
|---|---|
| `material_incomes.income_date` null | FIFO’ga kirmaydi; Siryolar’da “Sanasi yo‘q kirimlar: N” ogohlantirishi; qo‘lda tuzatish tavsiya etiladi |
| `netto_kg <= 0` | Lot hisobga olinmaydi; `data_warnings`ga yoziladi |
| `grams_per_unit <= 0` | Birikma hisobga olinmaydi; log/ogohlantirish |
| `qty * mgPerUnit` `BIGINT` chegarasidan oshadi | 400 `INVALID_QUANTITY`; real ma’lumotda kutilmaydi, lekin guard qo‘yiladi |
| `order_date` null | `created_at` ishlatiladi; ikkalasi null bo‘lsa 400 `ORDER_DATE_MISSING` |
| Variant B: lot mahsulotga biriktirilmagan | FIFO’ga kirmaydi; `NO_MAPPED_INCOME` / “unmapped” ro‘yxati (2A.2) |
| Variant B: allocation bor lotdan mahsulot biriktirishini olib tashlash | 409 `INCOME_PRODUCT_HAS_ALLOCATIONS`; mapping saqlanadi |
| Bir xil `doc_number`li ikki kirim | Bu normal; bog‘lanish `id` orqali, `doc_number` bo‘yicha emas |
| `permit_number` null | Ruxsat; UI’da `-` ko‘rsatiladi |
| `doc_number` null | Lot `id` orqali ishlaydi; UI `-` ko‘rsatadi; yangi kirimlarda majburiy qilish tavsiya etiladi |
| Buyurtma qatori dublikat barcode | `SUM(quantity)` bilan birlashtiriladi |
| Mahsulot `found=false` | Ehtiyoj yo‘q |
| Xom ashyo o‘chirilmoqda, allocation bor | `ON DELETE RESTRICT` sabab bloklanadi; endpoint 409 qaytaradi |
| Deklaratsiya o‘chirilmoqda, allocation bor | Bloklanadi; avval rasxodlarni qayta hisoblash/o‘chirish kerak |
| Buyurtma o‘chirilmoqda | `material_expenses` cascade, allocation’lar cascade; kirim qoldig‘i bo‘shaydi |
| `expense_date` o‘zgartirildi | Faqat hujjat sanasi; FIFO cutoff o‘zgarmaydi (Q1) |

---

## 4. API dizayni

### 4.1 Deklaratsiya qoldiqlari

**`GET /api/material-incomes/balances`**

Route tartibi: bu endpointni `GET /api/material-incomes/<id>` (kelajakda qo‘shilsa) va `/<id>/usage`dan oldin ro‘yxatdan o‘tkazish kerak; aks holda `balances` `id` sifatida parse qilinishi mumkin.

Query parametrlari:
- `material_id` (ixtiyoriy) — bitta xom ashyo;
- `only_remaining=true` (ixtiyoriy) — faqat qoldig‘i borlar;
- `include_zero=false` (ixtiyoriy) — nol qoldiqni yashirish.

Javob:

```json
{
  "incomes": [
    {
      "id": 41,
      "raw_material_id": 5,
      "material_name": "Limon efir moyi",
      "material_code": "LM-01",
      "doc_number": "DEK-2025-001",
      "permit_number": null,
      "income_date": "2025-01-10",
      "fifo_eligible": true,
      "netto_kg": 100.000,
      "allocated_kg": 40.000,
      "remaining_kg": 60.000,
      "netto_mg": 100000000,
      "allocated_mg": 40000000,
      "remaining_mg": 60000000
    }
  ],
  "meta": {
    "unallocated_expense_rows": 0,
    "unallocated_expense_kg": 0.0,
    "null_income_date_count": 0
  }
}
```

`meta.unallocated_expense_rows` — allocation’siz qolgan `material_expenses` qatorlari soni. Backfillgacha bu 18 520 bo‘lishi mumkin; backfilldan keyin ham legacy qatorlar qolishi mumkin, shuning uchun 0 shart emas. `meta.null_income_date_count` — `income_date` null kirimlar soni; Siryolar’da “Sanasi yo‘q kirimlar: N” banneri uchun ishlatiladi.

SQL asosi:

```sql
SELECT
  i.id,
  i.raw_material_id,
  r.name,
  r.code,
  i.doc_number,
  i.permit_number,
  i.income_date,
  (i.income_date IS NOT NULL) AS fifo_eligible,
  i.netto_kg,
  COALESCE(SUM(a.quantity_mg), 0) AS allocated_mg,
  (i.netto_kg * 1000000)::bigint AS netto_mg,
  (i.netto_kg * 1000000)::bigint - COALESCE(SUM(a.quantity_mg), 0) AS remaining_mg
FROM material_incomes i
JOIN raw_materials r ON r.id = i.raw_material_id
LEFT JOIN material_expense_allocations a ON a.material_income_id = i.id
WHERE ($1::int IS NULL OR i.raw_material_id = $1)
GROUP BY i.id, r.id
ORDER BY r.name, i.income_date ASC, i.created_at ASC, i.id ASC;
```

`meta` uchun (global, material filtri bilan birga hisoblanishi mumkin):

```sql
SELECT
  COUNT(*) AS unallocated_expense_rows,
  COALESCE(SUM(e.quantity_kg), 0) AS unallocated_expense_kg
FROM material_expenses e
WHERE NOT EXISTS (
  SELECT 1
  FROM material_expense_allocations a
  WHERE a.expense_id = e.id
);

SELECT
  COUNT(*) FILTER (WHERE i.income_date IS NULL) AS null_income_date_count
FROM material_incomes i
WHERE ($1::int IS NULL OR i.raw_material_id = $1);
```

### 4.2 Deklaratsiya → buyurtma → mahsulot → miqdor

**`GET /api/material-incomes/<id>/usage`**

Javob:

```json
{
  "income": {
    "id": 41,
    "raw_material_id": 5,
    "material_name": "Limon efir moyi",
    "doc_number": "DEK-2025-001",
    "permit_number": null,
    "income_date": "2025-01-10",
    "netto_kg": 100.000,
    "allocated_kg": 40.000,
    "remaining_kg": 60.000
  },
  "orders": [
    {
      "order_id": 12,
      "order_number": "A-2025-12",
      "order_date": "2025-02-01",
      "total_kg": 10.000,
      "products": [
        {
          "barcode": "2000000001",
          "product_name": "Krem 50 ml",
          "product_qty": 1000,
          "quantity_kg": 6.000
        },
        {
          "barcode": "2000000002",
          "product_name": "Krem 100 ml",
          "product_qty": 2000,
          "quantity_kg": 4.000
        }
      ]
    }
  ]
}
```

SQL:

```sql
SELECT
  o.id,
  o.order_number,
  o.order_date,
  e.product_barcode,
  p.name AS product_name,
  oi.quantity AS product_qty,
  SUM(a.quantity_mg) AS quantity_mg
FROM material_expense_allocations a
JOIN material_expenses e ON e.id = a.expense_id
JOIN orders o ON o.id = e.order_id
LEFT JOIN products p ON p.barcode = e.product_barcode
LEFT JOIN order_items oi
  ON oi.order_id = e.order_id AND oi.barcode = e.product_barcode
WHERE a.material_income_id = $1
GROUP BY o.id, e.product_barcode, p.name, oi.quantity
ORDER BY o.order_date ASC, o.id ASC, e.product_barcode ASC;
```

Dart’da buyurtma bo‘yicha guruhlanadi. `product_qty` bir xil barcode uchun bir nechta `order_items` bo‘lsa, `LEFT JOIN` ko‘paytirishi mumkin; shuning uchun `order_items`ni oldindan `GROUP BY barcode` qilib olish tavsiya etiladi (yoki alohida so‘rov).

### 4.3 `expense-report`ni kengaytirish

**`GET /api/orders/<id>/expense-report`** javobiga har bir item uchun `allocations` qo‘shiladi:

```json
{
  "material_id": 5,
  "material_name": "Limon efir moyi",
  "material_code": "LM-01",
  "unit": "kg",
  "total_kg": 10.0,
  "allocation_total_kg": 10.0,
  "unallocated_kg": 0.0,
  "items": [
    {
      "product_barcode": "2000000001",
      "product_name": "Krem 50 ml",
      "quantity_kg": 6.0,
      "product_qty": 1000,
      "grams_per_unit": 6.0,
      "expense_date": "2025-02-01",
      "allocations": [
        {
          "material_income_id": 41,
          "doc_number": "DEK-2025-001",
          "permit_number": null,
          "income_date": "2025-01-10",
          "quantity_kg": 6.0
        }
      ]
    }
  ]
}
```

`unallocated_kg > 0` bo‘lsa, bu legacy (backfill qilinmagan) qator. UI ogohlantiradi.

Implementatsiya: avvalgi `expRes` so‘rovi o‘zgarishsiz qoladi (`BE/lib/server.dart:1552-1571`), keyin allocation’lar alohida so‘rovda olinadi va `expense_id` bo‘yicha map qilinadi. Bu `JOIN` ko‘paytirishidan saqlaydi. `total_kg` va item `quantity_kg` allocation yig‘indisidan hisoblanadi (`SUM(quantity_mg) / 1000000.0`); allocation’siz legacy qatorlar uchun `material_expenses.quantity_kg` fallback bo‘lib qoladi.

### 4.4 `dalolatnoma-data`ni kengaytirish

**`GET /api/orders/<id>/dalolatnoma-data`** javobida har material uchun `declarations` ro‘yxati:

```json
{
  "category": "Kremlar",
  "total_pcs": 3000,
  "materials": [
    {
      "material_id": 5,
      "material_name": "Limon efir moyi",
      "unit": "kg",
      "total_kg": 10.0,
      "declarations": [
        {
          "material_income_id": 41,
          "doc_number": "DEK-2025-001",
          "permit_number": null,
          "income_date": "2025-01-10",
          "quantity_kg": 6.0
        },
        {
          "material_income_id": 42,
          "doc_number": "DEK-2025-002",
          "permit_number": null,
          "income_date": "2025-01-20",
          "quantity_kg": 4.0
        }
      ]
    }
  ]
}
```

Bu `dalolatnoma_screen.dart` va `combined_documents_screen.dart` uchun asosiy manba bo‘ladi: endi qo‘lda “eng yangi kirim” tanlanmaydi, haqiqiy FIFO allocation’lari ko‘rsatiladi.

### 4.5 Kirimni tahrirlash/o‘chirish qoidalari

Yangi allocation’lar paydo bo‘lgach, mavjud endpointlar xavfli:

| Endpoint | Hozir | Yangi qoida |
|---|---|---|
| `PUT /api/material-incomes/<id>` (`BE/lib/server.dart:1221-1278`) | Material umumiy `total_income >= total_expense`ni tekshiradi | Qo‘shimcha: shu kirimning `allocated_mg`idan kichik `netto_kg`ga ruxsat yo‘q; allocation bor bo‘lsa `income_date`ni o‘zgartirish taqiqlanadi (409); `raw_material_id` bu endpointda o‘zgarmaydi |
| `DELETE /api/material-incomes/<id>` (`1280-1288`) | Hech narsa tekshirmaydi | Allocation bo‘lsa 409: “Avval shu deklaratsiyadan foydalangan rasxodlarni qayta hisoblang” |
| `DELETE /api/raw-materials-catalog/<id>` (`1152-1160`) | Hech narsa tekshirmaydi | Allocation bo‘lsa 409; FK `RESTRICT` buni DB darajasida ham ta’minlaydi |
| `PUT /api/product-materials/<id>` (`BE/lib/server.dart:1341-1369`) | Grammni o‘zgartiradi | Eski rasxodlarga ta’sir qilmaydi; keyingi qayta hisoblashda yangi gramm ishlatiladi. Bu 5.3da ko‘rsatiladi |
| `PUT /api/material-incomes/<id>/products` (Variant B, yangi) | Mappingni to‘liq almashtiradi | Allocation mavjud mahsulotni olib tashlash 409 `INCOME_PRODUCT_HAS_ALLOCATIONS`; qolganlar yangilanadi |

Bu qoidalar “tarixiy rasxod qaysi deklaratsiyadan olingan” degan audit izini himoya qiladi.

### 4.6 Xatolik formati

Barcha yangi endpointlar va `calculate-expenses` uchun yagona format:

```json
{
  "error": "O'qiladigan xabar",
  "code": "MACHINE_READABLE_CODE",
  "details": {}
}
```

Kodlar:
- `INSUFFICIENT_MATERIAL` (409)
- `INCOME_HAS_ALLOCATIONS` (409)
- `MATERIAL_HAS_ALLOCATIONS` (409)
- `ORDER_NOT_FOUND` (404)
- `ORDER_DATE_MISSING` (400) — `order_date` va `created_at` ikkalasi null
- `INVALID_QUANTITY` (400)
- `INCOME_PRODUCT_HAS_ALLOCATIONS` (409, Variant B) — mavjud allocation’li mahsulot biriktirishini olib tashlash
- `MIGRATION_REQUIRED` (503) — agar allocation jadvali topilmasa (server boot tekshiruvi)

Frontend `ApiService`da `ApiException` klassi:

```dart
class ApiException implements Exception {
  final String message;
  final int statusCode;
  final String? code;
  final Map<String, dynamic>? details;
}
```

`calculateOrderExpensesWithDate` 409 javobini shu klassga o‘giradi; UI kamomad jadvalini ko‘rsatadi.

---

## 5. UI dizayni

### 5.1 Siryolar > Kirimlar tabi

**Fayl:** `FE/lib/screens/materials_screen.dart` (`365-409` hozirgi ro‘yxat).

O‘zgarishlar:

1. `_loadAll()`da `GET /api/material-incomes/balances` chaqiriladi (yoki mavjud `getMaterialIncomes` yonida yangi `getMaterialIncomeBalances`).
2. Har bir karta:
   ```
   Limon efir moyi
   Deklaratsiya: DEK-2025-001 | Ruxsatnoma: -
   Sana: 2025-01-10
   Qoldiq: 60.000 / 100.000 kg
   [████████░░░░░░] 60%
   ```
3. `Qoldiq bor` filtri (Katalog’dagi `_stockOnly` kabi, `materials_screen.dart:260-285`).
4. `meta.unallocated_expense_rows > 0` bo‘lsa, ro‘yxat tepasida sariq banner:
   > “Eski rasxodlarning bir qismi deklaratsiyalarga bog‘lanmagan. Qoldiq noto‘g‘ri ko‘rinishi mumkin. Backfill yakunlanmaguncha ehtiyot bo‘ling.”
5. `meta.null_income_date_count > 0` bo‘lsa, alohida sariq banner: **“Sanasi yo‘q kirimlar: N”**. Banner bosilganda faqat `fifo_eligible=false` kartalar ko‘rsatiladi; bunday kirimlar FIFO’da ishtirok etmasligi matnda yoziladi.
6. Kartaga bosilganda `IncomeUsageScreen` (yangi fayl) ochiladi: deklaratsiya bo‘yicha barcha buyurtmalar va mahsulotlar (4.2 endpointi).

### 5.2 Material detail (Katalog > material)

**Fayl:** `FE/lib/screens/materials_screen.dart:430-492`.

Hozir `_groupedExpenses` buyurtma bo‘yicha kg jamlaydi (`474-492`). Yangi ko‘rinish:

- **Deklaratsiyalar** bo‘limi: har kirim, qoldiq va progress.
- **Chiqim tafsiloti** bo‘limi: buyurtma bo‘yicha guruh; har buyurtma ostida mahsulotlar va kg; har mahsulot yonida deklaratsiya raqami.
- “Qayta hisoblash” tugmasi shu yerda emas, buyurtma tarixida qoladi.

Ma’lumot manbai: `GET /api/material-incomes/balances?material_id=...` + `GET /api/material-incomes/<id>/usage` (yoki bitta jamlangan endpoint). Hozirgi `getMaterialExpenses` (`FE/lib/services/api_service.dart:403-409`) faqat expense beradi; uni allocation bilan boyitish kerak.

### 5.3 Buyurtma rasxodi

**Fayllar:** `FE/lib/widgets/expense_report_view.dart`, `FE/lib/screens/orders_history_screen.dart`.

1. `_ExpenseProductRow` (`expense_report_view.dart:190-265`) ostida:
   ```
   Deklaratsiya: DEK-2025-001 — 6.000 kg
                 DEK-2025-002 — 4.000 kg
   ```
   Har biri chip yoki kichik qator.
2. Material tile sarlavhasida `Deklaratsiyalar: 2 ta` va umumiy kg.
3. `unallocated_kg > 0` bo‘lsa, qizil/sariq ikonka va “Eski rasxod — deklaratsiya bog‘lanmagan”.
4. `showExpenseCalculationDialog` (`268-397`) 409 xatosini tutadi va kamomad jadvalini ko‘rsatadi (5.5).

### 5.4 Dalolatnoma va combined documents

**Fayllar:** `FE/lib/screens/dalolatnoma_screen.dart`, `FE/lib/screens/combined_documents_screen.dart`.

Hozir:
- `_load()` har material uchun `getMaterialIncomes(materialId: ...)` chaqiradi va `incomes.first`ni tanlaydi (`dalolatnoma_screen.dart:64-69`; `combined_documents_screen.dart:73-77`).
- `getMaterialIncomes` `income_date DESC` qaytaradi (`BE/lib/server.dart:1181`), ya’ni default **eng yangi** kirim — FIFO’ga teskari.
- PDF/Excel’da bitta “Декларация №” ustuni bor (`dalolatnoma_screen.dart:356-365`, `513-536`; `combined_documents_screen.dart:527-547`).

Yangi:
1. `dalolatnoma-data` javobidagi `declarations` ishlatiladi; qo‘lda tanlash olib tashlanadi yoki faqat legacy holat uchun qoldiriladi.
2. Bitta material bir nechta deklaratsiyadan olingan bo‘lsa, ikki ko‘rinish (bu 2A dagi Variant A/B emas):
   - **Ko‘rinish 1 (tavsiya):** bitta material qatori, “Декларация №” katagida `DEK-001 (6.000 kg); DEK-002 (4.000 kg)`; “Нетто” — jami 10 kg; “Жами, дона” — bir marta.
   - **Ko‘rinish 2:** har deklaratsiya uchun alohida qator; “Жами, дона” faqat birinchi qatorda yoki proporsional bo‘linadi.
   Rasmiy hujjat talabi bo‘yicha Albert tasdiqlashi kerak (Q3). **TAXMIN**: bojxona formasi ko‘p deklaratsiyani bitta qatorda qabul qiladimi, noma’lum.
3. `selectedIncomes` map o‘rniga `declarationsByMaterial: Map<int, List<...>>` ishlatiladi; PDF/Excel builder’lar shunga moslanadi.
4. Agar buyurtma allocation’siz (legacy) bo‘lsa, eski qo‘lda tanlash saqlanadi va sariq ogohlantirish chiqadi.

### 5.5 Kamomad dialogi

**Fayl:** `FE/lib/widgets/expense_report_view.dart` (yoki yangi `shortage_dialog.dart`).

`ApiException.code == 'INSUFFICIENT_MATERIAL'` bo‘lsa:

```
Rasxod yozilmadi — xom ashyo yetarli emas

Xom ashyo            Talab      Mavjud     Kamomad
Limon efir moyi      12.345 kg  10.000 kg  2.345 kg
...

Eng eski mos kirimlar:
  DEK-2025-001 — 2025-01-10 — 10.000 kg qoldiq

[Yopish]  [Siryolarga o'tish]
```

Muhim matn: “Buyurtma saqlandi, lekin rasxod yozilmadi. Eski rasxodlar o‘zgartirilmadi.” Bu foydalanuvchiga rollback bo‘lganini aniq aytadi.

Agar `reason=INCOME_DATE_NULL` bo‘lsa, dialog “Sanasi yo‘q kirimlar FIFO’da ishtirok etmaydi” deb tushuntiradi va Siryolar’dagi warning’ga havola beradi. `reason=NO_MAPPED_INCOME` bo‘lsa (Variant B), “Bu mahsulot uchun deklaratsiya biriktirilmagan” va biriktirish ekraniga o‘tish tugmasi ko‘rsatiladi.

`order_screen.dart:247-262` ham shu dialogdan foydalanishi kerak: Excel yuklangach hisoblash 409 qaytarsa, foydalanuvchi kamomadni darhol ko‘radi.

### 5.6 Navigatsiya

Yangi alohida tab kerak emas: Siryolar allaqachon `main.dart:82-88`, `155-175` da bor. `IncomeUsageScreen` — push qilinadigan sahifa.

---

## 6. Eski 59 buyurtma / 18 520 qatorni backfill qilish

### 6.1 Hajm va taxminlar

- 59 buyurtma, 18 520 `material_expenses` qatori — foydalanuvchi bergan raqam, **TAXMIN**.
- Har bir yangi qator uchun kamida bitta allocation bo‘lishi kerak; legacy qatorlar bundan mustasno. Ba’zi qatorlar bir nechta kirimga bo‘linadi, shuning uchun allocation qatorlari 18 520 dan ko‘p bo‘lishi mumkin. **TAXMIN** — aniq son dry-run’da.
- Eski qatorlarda `expense_date` bo‘lmasligi mumkin; buyurtma sanasi ishlatiladi.
- Eski qatorlarning `quantity_kg` `DECIMAL(12,3)` — mg’ga aniq o‘tadi.

### 6.2 Tamoyillar

1. **Eski rasxod qayta hisoblanmaydi.** Mavjud `quantity_kg` haqiqat sifatida olinadi; faqat unga kirim lotlari taqsimlanadi. Retsept o‘zgargan bo‘lsa ham tarix buzilmaydi.
2. **FIFO global:** buyurtmalar `order_date ASC, created_at ASC, id ASC` tartibida; har buyurtma ichida materiallar va mahsulotlar deterministik tartibda.
3. **Legacy siyosati (Q4 tasdiqlangan):** eski `material_expenses` o‘zgartirilmaydi. Har bir qator alohida taqsimlanadi; to‘liq taqsimlanmasa, o‘sha qator “legacy” ro‘yxatiga chiqariladi va unga partial allocation yozilmaydi. Butun backfill rollback qilinmaydi.
4. **Hech qanday “soxta” allocation yo‘q:** kirim yetmasa, mavjud bo‘lmagan deklaratsiyaga bog‘lanmaydi.
5. **Bir marta:** backfill idempotent emas (u mavjud allocation’larni qayta yozmaydi). Ikkinchi marta ishlatishdan oldin **branch’da** qayta boshlash kerak; prodda `DELETE FROM material_expense_allocations` ni ishlatish taqiqlanadi, chunki u yangi rasxod allocation’larini ham o‘chiradi. Skript mavjud allocation’larni ko‘rsa to‘xtaydi.
6. **Sana yo‘q:** `order_date` null bo‘lsa `created_at`; ikkalasi null bo‘lsa buyurtma `ORDER_DATE_MISSING` bilan legacy/skip ro‘yxatiga tushadi; FIFO cutoff taxmin qilinmaydi.

### 6.3 Dry-run

**Fayl (taklif):** `BE/tool/backfill_expense_allocations.dart`

```powershell
# Neon BRANCH'ga ulanish (prod emas!)
$env:DATABASE_URL='postgresql://...branch...'
$env:BACKFILL_LABEL='dryrun-2026-12-11'

# 1) Hech narsa yozmaydigan hisobot
dart run tool\backfill_expense_allocations.dart --dry-run --out=backfill_dryrun.json

# 2) Faqat bitta buyurtma bilan sinov
dart run tool\backfill_expense_allocations.dart --dry-run --order-id=123 --verbose

# 3) Haqiqiy yozish (dry-run va legacy ro'yxati ko'rib chiqilgach)
dart run tool\backfill_expense_allocations.dart --apply --confirm=YES
```

Dry-run hisoboti (misol; aniq raqamlar dry-run’da chiqadi):

```json
{
  "label": "dryrun-2026-12-11",
  "orders_total": 59,
  "orders_with_expenses": 59,
  "expense_rows": 18520,
  "expense_kg": 12345.678,
  "materials": [
    {
      "raw_material_id": 5,
      "material_name": "Limon efir moyi",
      "income_kg": 100.0,
      "expense_kg": 90.0,
      "allocated_kg": 90.0,
      "remaining_kg": 10.0,
      "shortage_kg": 0.0
    }
  ],
  "shortages": [],
  "orders_with_shortage": [],
  "legacy_unallocated": [
    {
      "expense_id": 98765,
      "order_id": 12,
      "raw_material_id": 5,
      "product_barcode": "2000000001",
      "quantity_kg": 2.345,
      "reason": "INSUFFICIENT_BALANCE"
    }
  ],
  "orders_missing_date": [],
  "warnings": [
    {"type": "NULL_INCOME_DATE", "income_id": 7},
    {"type": "DUPLICATE_BARCODE", "order_id": 12, "barcode": "2000000001"}
  ]
}
```

Dry-run **read-only** tranzaksiyada (`REPEATABLE READ READ ONLY`) ishlaydi, shunda 18 520 qator bo‘ylab hisoblash paytida ma’lumot siljib ketmaydi.

### 6.4 Neon BRANCH jarayoni

Neon’da branch — copy-on-write nusxa; prodga tegmasdan migratsiya va backfill’ni sinash uchun ideal.

1. **Branch yaratish:** Neon konsol/API orqali `backfill-2026-12-11` branch’ini `main`dan yaratish. (Bu vazifada bajarilmaydi.)
2. **Ulanish:** branch’ning `DATABASE_URL`ini environment’ga qo‘yish. Prod URL hech qachon ishlatilmaydi.
3. **Migratsiya:** `015_material_expense_allocations.sql`ni branch’da qo‘llash (`PROJECT.md:116-120` usulida yoki `psql` bilan).
4. **Dry-run:** yuqoridagi skript; natijani JSON/CSV qilib Albert’ga ko‘rsatish.
5. **Kamomadlarni ko‘rib chiqish:** branch’da `legacy_unallocated` ro‘yxatini ko‘rish; iloji bo‘lsa kirim qo‘shish. Legacy qatorlar backfill’ni to‘xtatmaydi.
6. **Apply:** branch’da `--apply --confirm=YES`; verification SQL (6.6)ni ishga tushirish.
7. **Prod:** prod oldidan Neon snapshot yoki yana bir branch; keyin migratsiya + backfill. Maintenance oynasi.
8. **Post-verify:** 6.6 query’lari prodda; UI’da legacy banner va `legacy_unallocated` ro‘yxati. `meta.unallocated_expense_rows` 0 bo‘lishi shart emas — qolganlar legacy.

### 6.5 Backfill algoritmi

```text
BEGIN
  pg_advisory_xact_lock(hashtext('material_expense_allocations_backfill'))

  orders = SELECT id, order_date, created_at
           FROM orders
           WHERE EXISTS (SELECT 1 FROM material_expenses e WHERE e.order_id=orders.id)
           ORDER BY COALESCE(order_date, created_at), id

  materialIds = SELECT DISTINCT raw_material_id FROM material_expenses
  -- barcha kerakli lotlarni bitta so'rovda, global id ASC bo'yicha qulflash
  lock all = SELECT i.id FROM material_incomes i
             WHERE i.raw_material_id = ANY(materialIds)
               AND i.income_date IS NOT NULL
             ORDER BY i.id ASC
             FOR UPDATE

  for order in orders:
    orderDate = date(order.order_date ?? order.created_at)
    if orderDate == null:
      legacy.add({order_id: order.id, reason: 'ORDER_DATE_MISSING'})
      continue

    expenses = SELECT id, raw_material_id, product_barcode, quantity_kg
               FROM material_expenses
               WHERE order_id = order.id
               ORDER BY raw_material_id, product_barcode, id

    for materialId in sorted(expenses.raw_material_id):
      -- qulflangan lotlardan faqat shu buyurtma cutoff'iga moslarini o'qish
      lots = SELECT ... (3.2)

      for expense in expenses.of(materialId) sorted by (product_barcode, id):
        requiredMg = (expense.quantity_kg * 1000000)::bigint
        plan = allocateFifo(lots, requiredMg)  -- nusxa; lotlarni sarflamaydi
        if !plan.isComplete:
          legacy.add({expense, reason, shortage})
          continue                             -- lotlar keyingi qatorlar uchun qoladi
        write plan.chunks; lots -= chunks

  -- verification queries ichida
  COMMIT
```

Eslatma: backfill’da `material_expenses` qatorlari o‘chirilmaydi/yangilanmaydi; faqat allocation’lar qo‘shiladi. To‘liq taqsimlanmagan qatorlar allocation’siz qoladi va `legacy_unallocated` ro‘yxatiga chiqariladi; ularga partial allocation yozilmaydi.

Legacy rejimda kamomad butun tranzaksiyani rollback qilmaydi: qator ro‘yxatga yoziladi, lotlar keyingi qatorlar uchun qoladi. Skript `--out` JSON’da `legacy_unallocated` va sabablarini beradi. Backfill paytida API yozuvlari to‘xtatilishi yoki maintenance rejimida bo‘lishi kerak; aks holda yangi rasxodlar bilan FIFO raqobatlashadi.

### 6.6 Verification SQL

```sql
-- 1) Allocation mavjud expense to'liq qoplanganmi? (legacy'lar bu query'ga kirmaydi)
SELECT e.id, e.order_id, e.raw_material_id, e.quantity_kg,
       COALESCE(SUM(a.quantity_mg), 0) AS allocated_mg,
       (e.quantity_kg * 1000000)::bigint AS expected_mg
FROM material_expenses e
JOIN material_expense_allocations a ON a.expense_id = e.id
GROUP BY e.id
HAVING (e.quantity_kg * 1000000)::bigint <> COALESCE(SUM(a.quantity_mg), 0);

-- 2) Har bir kirim qoldig'i manfiy emasmi?
SELECT i.id, i.netto_kg,
       COALESCE(SUM(a.quantity_mg), 0) AS allocated_mg,
       (i.netto_kg * 1000000)::bigint AS netto_mg
FROM material_incomes i
LEFT JOIN material_expense_allocations a ON a.material_income_id = i.id
GROUP BY i.id
HAVING COALESCE(SUM(a.quantity_mg), 0) > (i.netto_kg * 1000000)::bigint;

-- 3) Allocation materiali expense materialiga mosmi?
SELECT a.id, e.raw_material_id AS expense_material,
       i.raw_material_id AS income_material
FROM material_expense_allocations a
JOIN material_expenses e ON e.id = a.expense_id
JOIN material_incomes i ON i.id = a.material_income_id
WHERE e.raw_material_id <> i.raw_material_id;

-- 4) FIFO cutoff buzilmaganmi?
SELECT a.id, o.id AS order_id, o.order_date, i.income_date
FROM material_expense_allocations a
JOIN material_expenses e ON e.id = a.expense_id
JOIN orders o ON o.id = e.order_id
JOIN material_incomes i ON i.id = a.material_income_id
WHERE i.income_date > COALESCE(o.order_date, o.created_at)::date;

-- 5) Legacy: allocation'siz qolgan expense qatorlari (ruxsat etiladi)
SELECT e.id, e.order_id, e.raw_material_id, e.product_barcode, e.quantity_kg
FROM material_expenses e
WHERE NOT EXISTS (
  SELECT 1 FROM material_expense_allocations a WHERE a.expense_id = e.id
)
ORDER BY e.order_id, e.raw_material_id, e.id;

-- 6) Material bo'yicha jamlar
SELECT r.id, r.name,
  (SELECT COALESCE(SUM(netto_kg), 0)
     FROM material_incomes i WHERE i.raw_material_id = r.id) AS income_kg,
  (SELECT COALESCE(SUM(quantity_kg), 0)
     FROM material_expenses e WHERE e.raw_material_id = r.id) AS expense_kg,
  (SELECT COALESCE(SUM(a.quantity_mg), 0) / 1000000.0
     FROM material_expense_allocations a
     JOIN material_expenses e2 ON e2.id = a.expense_id
    WHERE e2.raw_material_id = r.id) AS allocated_kg,
  (SELECT COALESCE(SUM(quantity_kg), 0)
     FROM material_expenses e WHERE e.raw_material_id = r.id)
  -
  (SELECT COALESCE(SUM(a.quantity_mg), 0) / 1000000.0
     FROM material_expense_allocations a
     JOIN material_expenses e2 ON e2.id = a.expense_id
    WHERE e2.raw_material_id = r.id) AS legacy_kg
FROM raw_materials r
ORDER BY r.name;
```

1–4 query’lar **bo‘sh** qaytishi shart. 5-query — legacy ro‘yxati; bo‘sh bo‘lishi shart emas. 6-queryda `allocated_kg <= expense_kg`; `legacy_kg` — farq.

### 6.7 Rollback va legacy siyosati

- **Backfill rollback:** faqat branch’dagi sinov nusxasida `DELETE FROM material_expense_allocations;` yoki branch’ni o‘chirish. Prodda bu jadvalni to‘liq tozalash taqiqlanadi.
- **Migratsiya rollback:** `DROP TABLE material_expense_allocations;`. `quantity_kg`ni `DECIMAL(12,3)`ga qaytarish tavsiya etilmaydi — mg aniqligi yo‘qoladi; kengaytirilgan ustun qolishi mumkin.
- **Neon branch:** prod muammo bo‘lsa, branch’dan tiklash yoki snapshot’dan qaytish.
- **Legacy siyosati (Q4 tasdiqlangan):** eski buyurtmalar allocation’siz qolishi mumkin; ular `legacy_unallocated` ro‘yxatida va UI’da “legacy” deb belgilanadi. Yangi buyurtmalar strict FIFO bilan ishlaydi. Bu endi qaror; TAXMIN emas.

### 6.8 Risklar

| Risk | Ehtimol | Ta’sir | Chora |
|---|---|---|---|
| Tarixiy kirim yetmaydi | O‘rta | Qator legacy ro‘yxatiga tushadi; abort emas | Dry-run/apply `legacy_unallocated`; kirimlarni to‘ldirish |
| `income_date` null | Past | FIFO’ga kirmaydi | Siryolar warning; qo‘lda tuzatish |
| Bir xil `doc_number` | Yuqori | Adashtirish | `id` bilan ishlash; UI’da ID ham ko‘rsatish |
| `permit_number` hammasi null | Yuqori | Hujjatda bo‘sh | `-` ko‘rsatish; kelajakda to‘ldirish |
| 18 520 qator + allocation = katta tranzaksiya | O‘rta | Uzoq lock | Maintenance oynasi; branch’da sinov |
| Backfill uzoq tranzaksiyasi | O‘rta | Locklar uzoq | Alohida connection, maintenance oynasi |
| Eski `expense_date` yo‘q | O‘rta | Sana noto‘g‘ri | Buyurtma sanasi fallback; ikkalasi null bo‘lsa 400 |
| Variant B: mapping yo‘q | Yuqori | Lot ishlatilmaydi | Mapping backfill; “unmapped” banner (2A.2) |
| Rasmiy dalolatnoma formati | O‘rta | Hujjat rad etilishi | Albert bilan tasdiqlash (Q3) |

---

## 7. Ish rejasi va ochiq savollar

### 7.1 Qadamlar (har biri 1–2 fayl)

| # | Qadam | Fayl(lar) | Natija / tekshiruv |
|---|---|---|---|
| 1 | Migratsiya 015 | `BE/migrations/015_material_expense_allocations.sql` | Branch’da `BEGIN/COMMIT` muvaffaqiyatli; jadval/indexlar mavjud; `public.orders` talabi bajarilgan; backfillgacha 1- va 5-query’lar allocation’siz qatorlarni ko‘rsatadi (kutilgan) |
| 2 | Sof FIFO funksiyasi + unit testlar | `BE/lib/services/fifo_allocator.dart`, `BE/test/fifo_allocator_test.dart` | T1–T9, T13–T18 o‘tadi |
| 3 | `calculate-expenses`ni alohida Connection + `runTx`ga ko‘chirish | `BE/lib/server.dart` | T2, T6, T10–T12, T16–T17; 409 kamomad; rollback; `finally close()` |
| 4 | Balans va usage endpointlari | `BE/lib/server.dart`, `BE/tool/test_material_allocations_api.dart` | 4.1–4.2 javoblari; qoldiq manfiy emas |
| 5 | `expense-report` + `dalolatnoma-data` kengaytirish | `BE/lib/server.dart` | `allocations`/`declarations` maydonlari; eski javob buzilmaydi |
| 6 | Kirim edit/delete qoidalari | `BE/lib/server.dart` | Allocation bor kirim 409; netto qoldiqdan kam bo‘lmaydi |
| 7 | Frontend API client | `FE/lib/services/api_service.dart` | `getMaterialIncomeBalances`, `getMaterialIncomeUsage`, `ApiException` |
| 8 | Siryolar qoldiqlari va usage UI | `FE/lib/screens/materials_screen.dart`, `FE/lib/screens/income_usage_screen.dart` | 5.1–5.2; qoldiq/progress; legacy banner; “Sanasi yo‘q kirimlar: N” |
| 9 | Buyurtma rasxodi deklaratsiyalari | `FE/lib/widgets/expense_report_view.dart`, `FE/lib/screens/orders_history_screen.dart` | 5.3; deklaratsiya chip’lari; kamomad dialogi |
| 10 | Order screen kamomad oqimi | `FE/lib/screens/order_screen.dart` | 409da buyurtma saqlanadi, rasxod yozilmaydi; aniq xabar |
| 11 | Dalolatnoma/combined documents | `FE/lib/screens/dalolatnoma_screen.dart`, `FE/lib/screens/combined_documents_screen.dart` | 5.4; allocation asosidagi deklaratsiyalar |
| 12 | Backfill skripti | `BE/tool/backfill_expense_allocations.dart` | Dry-run JSON; branch’da apply; `legacy_unallocated` ro‘yxati |
| 13 | `setup-materials`ni yopish | `BE/lib/server.dart` | Runtime DDL yo‘q; 410 yoki yo‘riqnoma |

**Variant B tanlansa:** yuqoridagi 1–13 ga 2A.2 dagi 14–18 qadamlar qo‘shiladi (016 jadval, mapping API, allocator B, UI mapping, mapping backfill/testlar).

Har bir qadamdan keyin: `dart analyze` (backend/frontend), unit testlar, branch’da API smoke test. Commit faqat alohida vazifada.

### 7.2 Qabul mezonlari

1. Yangi buyurtma uchun har bir `material_expenses` qatori kamida bitta `material_expense_allocations` qatoriga ega (legacy qatorlar bundan mustasno).
2. Har bir expense bo‘yicha allocation’lar `quantity_mg` yig‘indisi `quantity_kg * 1e6`ga teng.
3. Har bir kirim bo‘yicha allocation yig‘indisi `netto_kg * 1e6`dan oshmaydi.
4. FIFO: allocation’lar `income_date ASC, created_at ASC, id ASC`; `income_date <= order_date`. `order_date` null bo‘lsa `created_at`; ikkalasi null bo‘lsa 400 `ORDER_DATE_MISSING`.
5. Kamomadda 409, `shortages` to‘liq ro‘yxat, DB’da hech qanday yangi yozuv yo‘q; eski holat saqlanadi.
6. `expense-report` va `dalolatnoma-data` deklaratsiya raqamlarini beradi.
7. Siryolar > Kirimlar qoldiqni ko‘rsatadi; 0 qoldiq filtri ishlaydi; `income_date` null kirimlar uchun “Sanasi yo‘q kirimlar: N” banneri ko‘rinadi.
8. Backfill dry-run 59/18 520ni qamrab oladi; apply’dan keyin 1–4 verification query’lari bo‘sh, legacy ro‘yxati alohida ko‘rinadi.
9. Runtime `CREATE TABLE` yo‘q; migratsiya — yagona sxema manbasi.
10. `income_date` null lotlar FIFO’ga kirmaydi va hech qanday allocation olmaydi.
11. Variant B tanlansa, har bir allocation `material_income_products`dagi mos mappingga ega; Variant A da bu talab yo‘q.
12. 2A.1/2A.2 dan biri tanlanmaguncha hech biri “yakuniy” deb belgilanmaydi.

### 7.3 Qarorlar va ochiq savollar

| # | Savol / qaror | Qaror | Holat |
|---|---|---|---|
| Q1 | FIFO cutoff — `orders.order_date`mi yoki dialogda tanlangan `expense_date`mi? | `orders.order_date`; null bo‘lsa `orders.created_at`; ikkalasi null bo‘lsa 400 `ORDER_DATE_MISSING`. Dialog sanasi — faqat hujjat sanasi | **Tasdiqlangan** |
| Q2 | Deklaratsiya identifikatori — `doc_number`mi, `permit_number`mi, ikkalasi? | Ikkalasi ko‘rsatiladi; bog‘lanish `id` orqali. `permit_number` null bo‘lsa `-` | **Albert qarori** |
| Q3 | Bitta material bir nechta deklaratsiyadan olinganda rasmiy dalolatnomada qanday yoziladi? | Bitta qatorda `DEK-001 (6 kg); DEK-002 (4 kg)` yoki har deklaratsiya alohida qator; ilovada batafsil | **Albert qarori**; **TAXMIN** — bojxona talabi |
| Q4 | Tarixiy kamomad bo‘lsa backfill qanday bo‘lsin? | Eski `material_expenses` o‘zgartirilmaydi; to‘liq taqsimlanmagan qatorlar “legacy” ro‘yxatiga chiqariladi; DB’da partial allocation yozilmaydi | **Tasdiqlangan** |
| Q5 | Allocation bor kirimni tahrirlash/o‘chirishga ruxsat bormi? | `raw_material_id`/`income_date` taqiqlanadi; netto qoldiqdan kam bo‘lmaydi; delete 409 | **Tasdiqlangan** |
| Q6 | UI’da kg necha xona? | 3 xona (mavjud uslub); DB’da mg aniq | Ochiq — tasdiqlanmagan |
| Q7 | Qayta hisoblash tarixi saqlanishi kerakmi (audit)? | Hozircha yo‘q; faqat joriy holat. Kelajakda `expense_revisions` | Ochiq — tasdiqlanmagan |
| Q8 | Eski buyurtmalar backfillgacha qanday ko‘rinsin? | “Legacy — deklaratsiya bog‘lanmagan” banner; yangi hisoblash strict | **Tasdiqlangan** |
| Q9 | `income_date` null bo‘lgan kirimlar? | FIFO’ga kirmaydi; Siryolar’da “Sanasi yo‘q kirimlar: N” ogohlantirishi | **Tasdiqlangan** |
| Q10 | Bir xil `doc_number`li kirimlar normalmi? | Ha; bog‘lanish `id` bilan | **Tasdiqlangan** |
| Q11 | Vaqt mintaqasi (date cast) qanday? | DB `order_date::date`; server TZ’ga bog‘liq emas | Ochiq — **TAXMIN** |
| Q12 | `material_expenses`ni mahsulot kesimida qoldirishmi yoki material kesimida jamlashmi? | Mahsulot kesimida qoladi (mavjud hisobotlar uchun) | **Tasdiqlangan** |

**A/B qarori:** 2A bo‘limidagi “Variant A — xom ashyo FIFO” va “Variant B — mahsulotga biriktirish” 12 ta savoldan alohida; u ham Albert/biznes qarori. Tanlanmaguncha hech biri yakuniy emas.

### 7.4 Qamrovdan tashqari (keyingi bosqichlar)

- `fh` ombor moduli bilan integratsiya (bu dizayn faqat legacy siryo jadvallari).
- Xarid narxi, partiya tannarxi, FIFO qiymat hisobi (hozir faqat miqdor).
- Ko‘p zavod/factory scoping.
- Rasxodni bekor qilish (reversal) va audit jurnali.
- Avtomatik kirim qo‘shish (import) va deklaratsiya fayllarini OCR qilish.
- Ruxsatnomalar (permissions) va foydalanuvchi rollari.

---

## Ilova A. Fayl:qator indeksi

**Backend:**
- `BE/lib/server.dart:730-748` — `orders`, `order_items` jadvallari
- `BE/lib/server.dart:787-808` — buyurtma yaratish
- `BE/lib/server.dart:843-868` — buyurtma qatorlarini saqlash
- `BE/lib/server.dart:1047-1109` — `setup-materials`, jadvallar
- `BE/lib/server.dart:1113-1133` — raw materials catalog
- `BE/lib/server.dart:1164-1194` — material incomes GET
- `BE/lib/server.dart:1221-1288` — income PUT/DELETE
- `BE/lib/server.dart:1407-1439` — material expenses GET
- `BE/lib/server.dart:1442-1530` — calculate-expenses
- `BE/lib/server.dart:1533-1612` — expense-report
- `BE/lib/server.dart:1772-1840` — dalolatnoma-data
- `BE/lib/database/connection.dart:5-61` — bitta statik connection
- `BE/pubspec.lock:180-187` — postgres 3.4.8
- `BE/migrations/001_warehouse_types_and_regime51.sql:14` — `BEGIN`
- `BE/migrations/008_module_corrections.sql:6-19` — `BEGIN/COMMIT`
- `BE/migrations/014_hr_payroll_v2.sql:1-16` — migratsiya izoh uslubi
- `BE/PROJECT.md:87-90` — Neon, `fh` + `public`
- `BE/PROJECT.md:116-120` — migratsiyani qo‘llash

**Frontend:**
- `FE/lib/screens/materials_screen.dart:102-190` — kirim dialogi
- `FE/lib/screens/materials_screen.dart:198-205` — Siryolar tablari
- `FE/lib/screens/materials_screen.dart:365-409` — kirimlar ro‘yxati
- `FE/lib/screens/materials_screen.dart:430-492` — material detail
- `FE/lib/screens/orders_history_screen.dart:253-307` — report/calculate
- `FE/lib/screens/orders_history_screen.dart:350-392` — rasxod bo‘limi
- `FE/lib/widgets/expense_report_view.dart:190-265` — mahsulot qatori
- `FE/lib/widgets/expense_report_view.dart:268-397` — hisoblash dialogi
- `FE/lib/screens/order_screen.dart:247-262` — saqlash + calculate
- `FE/lib/screens/order_screen.dart:599-631` — “Siryo chiqimi”
- `FE/lib/screens/dalolatnoma_screen.dart:54-69` — kirimlarni yuklash
- `FE/lib/screens/dalolatnoma_screen.dart:230-280` — kirim tanlash
- `FE/lib/screens/dalolatnoma_screen.dart:356-365` — PDF deklaratsiya
- `FE/lib/screens/dalolatnoma_screen.dart:513-536` — Excel deklaratsiya
- `FE/lib/screens/combined_documents_screen.dart:60-77` — kirimlarni yuklash
- `FE/lib/screens/combined_documents_screen.dart:339-385` — material qatori
- `FE/lib/screens/combined_documents_screen.dart:527-547` — jadval sarlavhalari
- `FE/lib/services/api_service.dart:291-326` — incomes API
- `FE/lib/services/api_service.dart:345-362` — report/calculate API
- `FE/lib/services/api_service.dart:403-409` — material expenses API
- `FE/lib/main.dart:82-88`, `155-175` — navigatsiya

**Yangi fayllar (reja):**
- `BE/migrations/015_material_expense_allocations.sql` — allocation jadvali, indekslar
- `BE/lib/services/fifo_allocator.dart` — sof FIFO funksiyasi
- `BE/tool/backfill_expense_allocations.dart` — dry-run/apply backfill
- `FE/lib/screens/income_usage_screen.dart` — deklaratsiya → buyurtma tafsiloti
- Variant B tanlansa: `BE/migrations/016_material_income_products.sql`

---

## Ilova B. Hujjatda ishlatilgan belgilar

- **TAXMIN** — tekshirilmagan taxmin; branch yoki jonli sxema bilan tasdiqlanishi shart.
- **R1–R10** — biznes qoidalari (2.1).
- **T1–T18** — test senariylari (3.8).
- **P1–P10** — joriy kamchiliklar (1.2).
- **Q1–Q12** — qarorlar va ochiq savollar (7.3); bir qismi tasdiqlangan, Q2/Q3 Albert qarori.
- **2A** — Variant A/B qarori (xom ashyo FIFO yoki mahsulotga biriktirish).

---

**Yakuniy eslatma:** bu hujjat faqat dizayn. Keyingi qadam — 7.1-jadvaldagi 1–3 qadamlarni alohida branch’da bajarish, `015` migratsiyasini Neon branch’da sinash va 2A dagi Variant A/B hamda Q2/Q3 ni Albert bilan tasdiqlash. Shundan keyingina backfill va UI ishlariga o‘tish xavfsiz.
