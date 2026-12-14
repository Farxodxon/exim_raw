# Rasxodni deklaratsiya (kirim) bo‘yicha FIFO taqsimlash — texnik dizayn

**Holat:** faqat dizayn hujjati. Kod o‘zgartirilmagan, migratsiya ishga tushirilmagan, jonli bazaga ulanilmagan, commit/push qilinmagan.

**Sana:** 2026-12-12 (qaror sanasi: 2026-12-11)

**Repolar:**
- Frontend: `C:\dev\exim_raw` (qisqacha **FE**)
- Backend: `C:\dev\exim-raw-backend` (qisqacha **BE**)

**Maqsad:** Har bir rasxod qatorini u ishlatgan aniq kirim (deklaratsiya) lotiga bog‘lash; FIFO tartibida taqsimlash; kirim yetmasa hech narsa yozmaslik va aniq kamomad ro‘yxatini qaytarish; Siryolar va buyurtma hujjatlarida deklaratsiya qoldig‘i hamda chiqim tafsilotini ko‘rsatish.

**Asosiy qaror (2026-12-11):** Variant B tanlandi; `material_income_products` modeli o‘rniga **ruxsatnoma modeli** (`customs_permits`, `permit_materials`, `permit_products`, `material_incomes.permit_id`) ishlatiladi. Batafsil: 2A.

**Qamrovdan tashqari:** kod yozish, migratsiyani bajarish, Neon’ga ulanish, eski ma’lumotlarni haqiqiy backfill qilish, commit/push. Bu hujjat keyingi amalga oshirish bosqichi uchun spetsifikatsiya.

---

## 0. Qisqa xulosa

Hozir `material_expenses` jadvalida rasxod qaysi deklaratsiyadan olinganini ko‘rsatuvchi ustun ham, bog‘lovchi jadval ham yo‘q. `calculate-expenses` har safar eski rasxodlarni o‘chirib, mahsulot retsepti bo‘yicha qayta yozadi; tranzaksiya, FIFO, qoldiq tekshiruvi va kamomad javobi yo‘q (`BE/lib/server.dart:1442-1530`). Shu sababli:

- bitta rasxod bir nechta kirimga bo‘linishi mumkin emas;
- qaysi deklaratsiya qancha sarflangani ko‘rinmaydi;
- kirim yetmasa ham qatorlar yozilib qoladi;
- dalolatnoma ekranida deklaratsiya qo‘lda, eng yangi kirimdan tanlanadi (`FE/lib/screens/dalolatnoma_screen.dart:64-69`), bu FIFO qoidasiga zid.

Taklif: `material_expense_allocations` bog‘lovchi jadvali, `BIGINT` milligramm aniqligidagi miqdor, sof FIFO funksiyasi, har hisoblash uchun alohida `Connection`da `runTx` + `SELECT ... FOR UPDATE`, kamomadda `409` va to‘liq rollback, hamda deklaratsiya qoldig‘i/chiqim tafsiloti endpointlari. **Qaror:** deklaratsiya ruxsatnoma modeli (`customs_permits`, `permit_materials`, `permit_products`, `material_incomes.permit_id`) asos qilib olinadi; batafsil — 2A.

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

**Maqsad modeli (2A.2):** yuqoridagi jadval — bugungi holat. Qaror bo‘yicha `customs_permits`, `permit_materials`, `permit_products` qo‘shiladi va `material_incomes.permit_id` ustuni paydo bo‘ladi. Hozirgi runtime sxemada bu jadvallar/ustun yo‘q; 016 migratsiyasi yaratadi.

Muhim kuzatuvlar:

1. **`material_expenses` va `material_incomes` o‘rtasida runtime va migratsiya sxemasida hech qanday FK/bog‘lanish yo‘q.** Runtime sxemada faqat `raw_material_id` va `order_id` FK'lari bor (`BE/lib/server.dart:1091-1100`). `migrations/*.sql` ichida ham bu jadvallar umuman uchramaydi (001–014 fayllar tekshirildi). Jonli bazada qo‘lda qo‘shilgan FK bor-yo‘qligi branch’da tekshiriladi — **TAXMIN**.
2. **Schema drift mavjud.** Kod `material_expenses.expense_date` ustunini ishlatadi (`BE/lib/server.dart:1432`, `1507`, `1563`), lekin runtime `CREATE TABLE`da u yo‘q (`1091-1100`) va migratsiyalarda topilmadi. Xuddi shunday `product_materials.is_active` va `active_from` kodda ishlatiladi (`1318`, `1352`, `1489-1494`), runtime `CREATE`da yo‘q (`1080-1088`). Bu ustunlar jonli bazada qo‘lda qo‘shilgan bo‘lishi mumkin — **TAXMIN**, branch’da tekshirilishi shart.
3. `material_expenses.quantity_kg` — `NUMERIC(14,6)`, ya’ni gramm aniqligi (`BE/lib/server.dart:1097`). `product_materials.grams_per_unit` — `DECIMAL(10,3)` gramm (`1085`). `material_incomes.netto_kg` — `NUMERIC(14,6)` kg (`1068`).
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
- 016 qo‘llangach shu 51 kirimning barchasida `permit_id` null bo‘ladi. Yangi allocator ularni qabul qilmaydi; 2A.6 dagi qo‘lda biriktirish 2A.9 dagi 16 → 17 qadamlaridan oldin tugashi shart.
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
| R1 | Har bir kirim loti — `material_incomes.id`; uning identifikatsiyasi `doc_number` + `permit_id` + `netto_kg` + `income_date` | `doc_number` yagona bo‘lishi shart emas; bog‘lanish har doim `id` orqali; `permit_number` faqat ko‘rsatish uchun |
| R2 | Rasxod ehtiyoji = buyurtma qatori miqdori × `grams_per_unit` | Mahsulot topilmagan (`found=false`) yoki miqdor 0 bo‘lsa, ehtiyoj yo‘q |
| R3 | FIFO: eng eski `income_date`li kirimdan boshlanadi | Tartib: `income_date ASC, created_at ASC, id ASC`; `income_date` null lotlar FIFO’ga kirmaydi |
| R4 | Faqat `income_date <= buyurtma sanasi` bo‘lgan kirimlar ishlatiladi | Buyurtma sanasi — `orders.order_date`, null bo‘lsa `orders.created_at`; ikkalasi null bo‘lsa hisoblash 400 `ORDER_DATE_MISSING` bilan to‘xtaydi |
| R5 | Bitta rasxod bir nechta kirimga bo‘linishi mumkin | Har bo‘lak alohida allocation qatori |
| R6 | Har bir kirim bo‘yicha allocation yig‘indisi `netto_kg`dan oshmaydi | Aniq milligrammda tekshiriladi |
| R7 | Kirim yetmasa **hech narsa yozilmaydi** | Tranzaksiya rollback; eski holat saqlanadi; barcha kamomadlar ro‘yxati qaytadi |
| R8 | Qayta hisoblash eski rasxod va allocation’larni birga o‘chiradi | Bitta tranzaksiyada; keyin yangi to‘liq to‘plam yoziladi |
| R9 | Miqdorlar butun milligrammda hisoblanadi | DB’da `BIGINT quantity_mg`; UI’da kg (3 yoki 6 xona) |
| R10 | Har bir allocation qatori qaysi buyurtma/mahsulot rasxodiga tegishli ekanini biladi | `expense_id` orqali |
| R11 | Kirim loti ruxsatnomaga biriktirilgan bo‘lishi shart | `material_incomes.permit_id IS NOT NULL`; null lot yangi allocatorga kirmaydi (`PERMIT_NOT_ASSIGNED`) |
| R12 | Kirim ruxsatnoma amal qilgan davrda bo‘lishi va ruxsatnoma mahsulotni qoplashi shart | `permit_date <= income_date <= valid_until`; `valid_until` null yoki davrdan tashqari bo‘lsa `PERMIT_EXPIRED`; mahsulot `permit_products`da bor |
| R13 | Limit 0 ga yetgach shu qator tugaydi | Ochiq alert yoziladi; boshqa mos ruxsatnoma bo‘lmasa `PERMIT_EXHAUSTED`, buyurtma bloklanmaydi. Allocatordagi eski warning-only qoida **BEKOR QILINGAN**; `PUT /api/material-incomes/<id>/permit` limitdan oshsa `409 PERMIT_LIMIT_EXCEEDED` qaytaradi (2A.2A/2A.4) |

### 2.2 Nega alohida jadval?

Bitta `material_expenses` qatori bir nechta kirimdan olinishi mumkin. Agar `material_income_id`ni to‘g‘ridan-to‘g‘ri `material_expenses`ga qo‘shsak, bitta rasxodni bir nechta kirimga bo‘lib bo‘lmaydi. Shuning uchun ko‘p-ko‘pga bog‘lanish kerak:

```
material_expenses 1 ─── N material_expense_allocations N ─── 1 material_incomes
```

Bu jadval faqat **rasxod → kirim loti** bog‘lanishini saqlaydi. Ruxsatnoma modeli boshqa o‘qda ishlaydi: `material_incomes.permit_id` → `customs_permits`, `permit_materials` va `permit_products`. Ikkalasini bitta jadvalga aralashtirmaslik kerak: allocation tarixiy sarfni, permit esa kirimning huquqiy/limit manbasini bildiradi.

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

- `material_incomes.netto_kg` `NUMERIC(14,6)` — 1 mg = 0.000001 kg, ya’ni 3 xonali kg qiymati har doim butun milligrammga aylanadi.
- `product_materials.grams_per_unit` `DECIMAL(10,3)` gramm — 0.001 g = 1 mg, ya’ni butun milligramm.
- `quantity_kg = qty × grams_per_unit / 1000` ko‘paytmasi ham butun milligramm bo‘ladi.
- `double` bilan hisoblashda yaxlitlash xatosi va qoldiqning “yo‘qolishi” oldini olinadi.
- Hisobotda kg kerak bo‘lsa, `quantity_mg / 1000000.0` yoki formatlangan satr ishlatiladi.

**Muhim:** jonli tur `NUMERIC(14,6)`. Agar mavjud `material_expenses.quantity_kg` `DECIMAL(12,3)` bo?lsa, 015 migratsiya faqat uni `DECIMAL(15,6)`ga ALTER qiladi. Bu mavjud qiymatlarni buzmaydi, faqat aniqlikni oshiradi.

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

-- Faqat mavjud ustun DECIMAL(12,3) bo'lsa ALTER qilinadi; 12,3 -> 15,6: mavjud qiymatlar aniq o'tadi, yangi rasxodlar mg aniqligida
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

**016_customs_permits.sql:** 2A.2 dagi jadvallar va `material_incomes.permit_id` ustuni. 015dan keyin qo‘llanadi. 016 dan keyin barcha mavjud kirimlarda `permit_id` null bo‘ladi; 51 tasini qo‘lda biriktirish 2A.6 va 2A.9, 16-qadam. 016 `public.orders`ga 015 kabi bog‘liq emas, lekin `raw_materials` va `material_incomes` mavjud bo‘lishi shart.

### Legacy sxema (Neon'da qo'lda yaratilgan)

Eski `public.material_expense_allocations` Neon'da `income_id` va `quantity_kg` ustunlari bilan qo'lda yaratilgan: `quantity_mg` ustuni yo'q va jadval 0 qatorli edi. Repoda `v_expense_alloc_mismatch`, `v_income_balances`, `trg_alloc_not_overdrawn` va `trg_check_income_not_overdrawn()` obyektlari yo'q edi; ularning yaratuvchisi noma'lum.

015 migratsiyasi legacy jadvalni bo'shligini tekshiradi: jadval bo'sh bo'lsa, bog'liq obyektlar bilan birga tavsiflangan legacy sxemani `DROP` qiladi va yangi `quantity_mg BIGINT` sxemasini, kerakli viewlar hamda trigger/funksiyani qayta yaratadi. Jadvalda biror qator bo'lsa, migratsiya exception beradi: `Eski material_expense_allocations bo'sh emas, qo'lda ko'rib chiq.`

**Test-015 baseline:** `mismatch_rows=18510`, `expenses_n=18520`, `expenses_kg=84061.848000`, `incomes_n=51`, `vib_rows=51`.

### 2.5 Runtime `CREATE TABLE`dan voz kechish

Hozir `/api/setup-materials` (`BE/lib/server.dart:1047-1109`) jadvallarni runtime’da yaratadi. Uning prodda qachon va necha marta chaqirilgani aniq emas — **TAXMIN**. Bu dizayn bilan:

1. Sxema manbasi — `migrations/015_...sql` va `migrations/016_customs_permits.sql`.
2. `/api/setup-materials` keyingi bosqichda DDL qilmaydi; 410 yoki “migratsiya ishlatilsin” javobini qaytaradi.
3. Server boot’idagi boshqa `ALTER TABLE`/`CREATE TABLE` chaqiruvlari ham asta-sekin migratsiyalarga ko‘chiriladi (bu vazifa doirasida faqat siryo jadvallari).
4. Yangi muhitni ko‘tarish tartibi: legacy setup → `migrations/001..016` → server.

Bu “runtime DDL” muammosini takrorlamaslik uchun muhim: hozirgi `setup-materials` idempotent bo‘lsa ham, sxema versiyalari va audit izi yo‘q.

---

## 2A. Qaror: ruxsatnoma modeli (Variant B tanlandi)

**Holat:** Variant B tanlandi. `material_income_products` modeli rad etildi; uning o‘rniga **customs permit** modeli ishlatiladi. Quyidagi sxema va qoidalar yakuniy qaror hisoblanadi. Bu qaror 2026-12-11 da qabul qilindi; implementatsiya bosqichlari 2A.9 va 7.1 da.

### 2A.1 Model qisqacha

- `customs_permits` — ruxsatnoma sarlavhasi: raqam, sana, amal qilish muddati, shartnomalar, izoh.
- `permit_materials` — ruxsatnoma qatorlari: nom, TNVED, limit (`net_kg`), qiymat, `import`/`local` bo‘limi va ixtiyoriy `raw_material_id`.
- `permit_products` — ruxsatnoma qamrab oladigan mahsulot: barcode, nom, TNVED va mahsulot limitlari (`qty_pcs`, `net_kg`, `value_usd`). 016 dagi mavjud ta’rifda faqat `product_barcode` bor; qo‘shimcha ustunlar 017 rejasida.
- `material_incomes.permit_id` — har bir kirim loti bitta ruxsatnomaga bog‘lanadi. Mavjud `material_incomes.permit_number TEXT` ko‘rsatish/legacy uchun qoladi; kanonik manba — `customs_permits.permit_number`.
- `material_expense_allocations` sxemasi o‘zgarmaydi; allocation baribir kirim lotiga (`material_income_id`) bog‘lanadi.

**Muhim:** `material_incomes.permit_id` null bo‘lgan lot yangi allocator tomonidan **qabul qilinmaydi**. Shu sababli 51 eski kirimni ruxsatnomaga biriktirish (2A.6) allocatorni yoqishdan oldin tugashi shart.

### 2A.2 Yangi jadvallar — `016_customs_permits.sql`

```sql
BEGIN;
SET LOCAL search_path TO public;

CREATE TABLE IF NOT EXISTS customs_permits (
  id              SERIAL PRIMARY KEY,
  permit_number   TEXT NOT NULL UNIQUE,
  permit_date     DATE,
  valid_until     DATE,
  contract_ids    TEXT[] NOT NULL DEFAULT '{}',
  notes           TEXT
);

CREATE TABLE IF NOT EXISTS permit_materials (
  id               SERIAL PRIMARY KEY,
  permit_id        INTEGER NOT NULL
                     REFERENCES customs_permits(id) ON DELETE CASCADE,
  line_no          INTEGER NOT NULL,
  name             TEXT NOT NULL,
  tnved            VARCHAR(20),
  net_kg           DECIMAL(15,3) NOT NULL CHECK (net_kg >= 0),
  value_usd        DECIMAL(15,2),
  section          VARCHAR(10) NOT NULL CHECK (section IN ('import', 'local')),
  raw_material_id  INTEGER REFERENCES raw_materials(id) ON DELETE SET NULL,
  UNIQUE (permit_id, line_no)
);

CREATE TABLE IF NOT EXISTS permit_products (
  permit_id        INTEGER NOT NULL
                     REFERENCES customs_permits(id) ON DELETE CASCADE,
  product_barcode  VARCHAR(20) NOT NULL,
  PRIMARY KEY (permit_id, product_barcode)
);

ALTER TABLE material_incomes
  ADD COLUMN IF NOT EXISTS permit_id INTEGER
    REFERENCES customs_permits(id) ON DELETE RESTRICT;

CREATE INDEX IF NOT EXISTS idx_permit_materials_material
  ON permit_materials(permit_id, raw_material_id);

CREATE INDEX IF NOT EXISTS idx_permit_products_barcode
  ON permit_products(product_barcode, permit_id);

CREATE INDEX IF NOT EXISTS idx_material_incomes_permit
  ON material_incomes(permit_id, raw_material_id, income_date);

COMMIT;
```

**Izohlar:**

- `material_income_products` jadvali yaratilmaydi; mahsulot–ruxsatnoma bog‘lanishi `permit_products` orqali amalga oshiriladi.
- `permit_materials.net_kg` — ruxsatnoma bo‘yicha **limit**; haqiqiy kirim miqdori `material_incomes.netto_kg`da.
- `permit_materials.raw_material_id` null bo‘lishi mumkin: ruxsatnoma qatori hali katalog materialiga bog‘lanmagan. Bunday qator limit nazoratida alohida ko‘rsatiladi (2A.4).
- `contract_ids` — tashqi shartnoma identifikatorlari. Bu repoda `contracts` jadvali topilmadi (backend audit), shuning uchun FK qo‘yilmaydi — **TAXMIN**.
- `permit_products.product_barcode`ga `products` FK qo‘yilmaydi; mavjud `product_materials` ham shunday (`BE/lib/server.dart:1080-1088`). Barcode API’da validatsiya qilinadi — **TAXMIN**.
- `material_incomes.permit_number` olib tashlanmaydi: eski ma’lumot va ko‘rsatish uchun qoladi. Yangi yozuvlarda kanonik `permit_number` `customs_permits`dan olinadi.
- 016 `015_material_expense_allocations.sql`dan keyin qo‘llanadi; `public.orders`ga bog‘liq emas, lekin `raw_materials` va `material_incomes` jadvallari mavjud bo‘lishi shart. Yangi muhit tartibi: legacy setup → `001..016`.

### 2A.2A Ruxsatnoma ma’lumotlari va kirim tekshiruvi

- **Saqlanadigan ma’lumotlar:** `customs_permits` — `permit_number`, `permit_date`, `valid_until`, `contract_ids`; `permit_materials` — `name`, `tnved`, `net_kg`, `value_usd`, `section`, `raw_material_id`; `permit_products` — mahsulot shtrix-kodi (`product_barcode`), nomi, `tnved`, `qty_pcs`, `net_kg`, `value_usd`.
- **Sxema reja:** repo’dagi `016_customs_permits.sql` `permit_products`da faqat `product_barcode`ni ta’riflaydi. `name`, `tnved`, `qty_pcs`, `net_kg`, `value_usd` ustunlari yo‘q; ularni qo‘shish uchun `017_permit_product_limits.sql` migratsiyasi rejalashtiriladi. Bu hozircha faqat reja — SQL yozilmagan va migratsiya bajarilmagan.
- **Kirimni ruxsatnomaga biriktirish:** `PUT /api/material-incomes/<id>/permit` yozishdan oldin shu `permit_id` + `raw_material_id` uchun boshqa biriktirilgan kirimlarning `netto_kg` yig‘indisini, tekshirilayotgan kirimni esa bir marta qo‘shib hisoblaydi. Natija shu ruxsatnoma/material uchun `permit_materials.net_kg` yig‘indisidan `<=` bo‘lishi shart; tenglik ruxsat etiladi.
- Limitdan oshsa `409 PERMIT_LIMIT_EXCEEDED`; `income_date` `permit_date..valid_until` oralig‘ida bo‘lmasa yoki `valid_until` null bo‘lsa `409 PERMIT_EXPIRED`. Har ikki holatda `material_incomes.permit_id` o‘zgartirilmaydi.
- **Mahsulot limiti:** buyurtma/rasxod bosqichida mahsulotning yig‘ilgan `qty_pcs`, `net_kg`, `value_usd` qiymatlari uni qoplaydigan `permit_products` limitlaridan oshmasligi tekshiriladi. Oshsa `PERMIT_PRODUCT_LIMIT_EXCEEDED`; bloklash yoki faqat ogohlantirish — ochiq savol (7.3).
- **GTD 44-grafa:** `РАЗ51 № RC...` matnidan `RC...` ruxsatnoma raqamini UI avtomatik taklif qiladi; foydalanuvchi tasdiqlamaguncha `permit_id` yozilmaydi.
- Bir xil xom ashyo bir nechta mahsulotda ishlatilsa, qaysi ruxsatnoma qo‘llanishi materialning o‘zigagina qarab emas, mahsulot barcode’i bo‘yicha `permit_products` mosligidan aniqlanadi.

### 2A.3 Allocator qoidasi

Ruxsatnoma modelida lot quyidagi shartlarning **hammasiga** mos bo‘lsa ishlatiladi:

1. `i.raw_material_id = M` — buyurtma ehtiyojining materiali.
2. `i.permit_id IS NOT NULL` — kirim ruxsatnomaga biriktirilgan.
3. `i.income_date IS NOT NULL AND i.income_date <= orderDate`.
4. `p.permit_date <= i.income_date AND i.income_date <= p.valid_until` — kirim ruxsatnoma amal qilgan davrda; `valid_until` null bo‘lsa `PERMIT_EXPIRED`.
5. `EXISTS (permit_products pp WHERE pp.permit_id = i.permit_id AND pp.product_barcode = <buyurtma mahsuloti>)` — ruxsatnoma shu mahsulotga biriktirilgan.

Mos lotlar ichida tartib: `income_date ASC, created_at ASC, id ASC` (FIFO). Qulflash esa 3.6 dagi global tartibda, `id ASC`.

```sql
-- Bitta (material, mahsulot) juftligi uchun mos lotlarni qulflash
SELECT i.id
FROM material_incomes i
JOIN customs_permits p ON p.id = i.permit_id
WHERE i.raw_material_id = $1
  AND i.permit_id IS NOT NULL
  AND i.income_date IS NOT NULL
  AND i.income_date <= $2::date
  AND p.permit_date <= i.income_date
  AND i.income_date <= p.valid_until
  AND EXISTS (
    SELECT 1
    FROM permit_products pp
    WHERE pp.permit_id = p.id
      AND pp.product_barcode = $3
  )
ORDER BY i.id ASC
FOR UPDATE OF i;
```

Qulflangandan keyin qoldiqlar o‘qiladi; `permit_number` va `valid_until` javobga qo‘shiladi:

```sql
SELECT
  i.id,
  i.doc_number,
  i.permit_id,
  COALESCE(p.permit_number, i.permit_number) AS permit_number,
  p.valid_until,
  i.income_date,
  (i.netto_kg * 1000000)::bigint AS netto_mg,
  COALESCE((
    SELECT SUM(a.quantity_mg)
    FROM material_expense_allocations a
    WHERE a.material_income_id = i.id
  ), 0)::bigint AS allocated_mg
FROM material_incomes i
JOIN customs_permits p ON p.id = i.permit_id
WHERE i.raw_material_id = $1
  AND i.permit_id IS NOT NULL
  AND i.income_date IS NOT NULL
  AND i.income_date <= $2::date
  AND p.permit_date <= i.income_date
  AND i.income_date <= p.valid_until
  AND EXISTS (
    SELECT 1
    FROM permit_products pp
    WHERE pp.permit_id = p.id
      AND pp.product_barcode = $3
  )
ORDER BY i.income_date ASC, i.created_at ASC, i.id ASC;
```

**Bir lot bir nechta mahsulotga:** `permit_products` bir ruxsatnomani bir nechta mahsulotga bog‘lashi mumkin. Bitta lot A va B mahsulotiga mos bo‘lsa, A sarflagan mg B uchun ham kamayadi. Shu sababli allocator bitta umumiy `remainingByLot` xaritasini yuritadi; har bir juftlik shu xaritadan oladi. Juftliklar tartibi `(raw_material_id, product_barcode)` bo‘yicha deterministik. Bu ustuvorlik biznes tomonidan boshqacha belgilanishi mumkin — **TAXMIN**.

**Ruxsatnoma davri:** `income_date` `permit_date` va `valid_until` oralig‘ida bo‘lishi shart (2A.4); davrdan tashqaridagi yoki `valid_until`i null kirim `PERMIT_EXPIRED` bo‘lib FIFO’ga kirmaydi.

### 2A.4 Ruxsatnoma bo‘yicha rasxod nazorati

1. **Qamrov:** rasxod faqat buyurtma mahsulotining barcode’i `permit_products`da bor ruxsatnomadan va shu ruxsatnomadagi mos `permit_materials.raw_material_id` qatoridan olinadi.
2. **Limit:** limit — mos `permit_materials.net_kg`. Ishlatilgan miqdor — shu `permit_id` hamda xom ashyo bo‘yicha bog‘langan `material_incomes` lotlarining `material_expense_allocations.quantity_mg` yig‘indisi (`BIGINT`, mg). Qoldiq mg’da hisoblanadi.
3. **Tugash ogohlantirishi:** limit qoldig‘i 0 ga yetganda `permit_material_alerts`ga (`permit_id`, `permit_material_id`, `raw_material_id`, `exhausted_at`, `acknowledged_at NULL`) yozuv qo‘shiladi. Bir `permit_id` + `raw_material_id` uchun bir vaqtda bitta ochiq yozuv bo‘ladi (`UNIQUE`, `acknowledged_at IS NULL`). Ko‘rish: `GET /api/permits/alerts`; tasdiqlash: `PUT /api/permits/alerts/<id>/acknowledge` (`acknowledged_at`ni belgilaydi).
4. **Keyingi buyurtmalar:** tugagan qatordan allocation yozilmaydi. Mahsulotga mos boshqa ruxsatnomada qoldiq bo‘lsa, uning kirimlari `income_date ASC, id ASC` FIFO tartibida olinadi. Mos ruxsatnomalarda qoldiq bo‘lmasa, tegishli `lines[]` qatori `status = PERMIT_EXHAUSTED` qaytaradi; buyurtma bloklanmaydi.
5. **Bitta deklaratsiya, ikki ruxsatnoma:** har ruxsatnomaga alohida `material_incomes` qatori yoziladi; `permit_id` turlicha, `doc_number` bir xil bo‘lishi mumkin. FIFO har bir ruxsatnoma doirasida yuritiladi.
6. **Muddat:** `income_date` `permit_date <= income_date <= valid_until` oralig‘ida bo‘lishi shart; aks holda lot `PERMIT_EXPIRED` sababli ishlatilmaydi. `valid_until IS NULL` ham `PERMIT_EXPIRED` hisoblanadi.
7. **Allocatorni yoqish gate’i:** eski kirimlarning 51/51 tasi ruxsatnomaga biriktirilgan; `permit_products` va ishlatiladigan `permit_materials.raw_material_id` mappinglari to‘liq; 017 mahsulot-limit ustunlari qo‘llangan; `PUT /api/material-incomes/<id>/permit` limit/sana tekshiruvi tayyor bo‘lishi shart. Bittasi bajarilmasa tegishli permit-aware oqim YOQILMAYDI.
8. **Ochiq savol:** tugagan xom ashyo uchun buyurtma bloklansinmi? Hozirgi qaror — yo‘q; qator `PERMIT_EXHAUSTED` bilan qaytadi, buyurtma saqlanadi. Mahsulot `qty_pcs`/`net_kg`/`value_usd` limitidan oshganda `PERMIT_PRODUCT_LIMIT_EXCEEDED`ni bloklash yoki ogohlantirish qilish ham ochiq savol.

**BEKOR QILINGAN eski qaror:** allocatordagi “limitdan oshsa faqat `PERMIT_LIMIT_EXCEEDED` ogohlantirish, bloklama yo‘q” siyosati. Endi tugagan limitdan keyin shu qatordan rasxod qilinmaydi; boshqa mos, qoldig‘i bor ruxsatnomaga o‘tiladi yoki `PERMIT_EXHAUSTED` qaytadi. Kirimni biriktirish endpointidagi alohida 409 tekshiruvi 2A.2A’da belgilangan.

### 2A.4A Bekor qilingan eski limit ogohlantirishi

> **BEKOR QILINGAN:** allocatordagi `over_kg`/`PERMIT_LIMIT_EXCEEDED` warning-only siyosati. `PERMIT_LIMIT_EXCEEDED` endi faqat kirimni biriktirish limiti oshganda 2A.2A bo‘yicha 409 sifatida ishlatiladi.
### 2A.5 Deklaratsiya qatorini ruxsatnoma qatoriga moslash

TNVED noyob emas: bir xil TNVED bir nechta `permit_materials` qatorida uchrashi mumkin. Shuning uchun **avtomatik yozish yo‘q**; tizim taklif beradi, foydalanuvchi tasdiqlaydi.

**API (taklif):**

- `POST /api/customs-permits/<id>/suggest-lines` — declaration qatorlari (`name`, `tnved`, `net_kg`, ixtiyoriy `doc_number`) yuboriladi; javobda mos `permit_materials` qatorlari va `remaining_kg` qaytadi.
- Taklif tartibi: aniq TNVED + normallashtirilgan nom; aniq TNVED; nom bo‘yicha; qolgan barcha qatorlar.
- Har bir taklifda `line_no`, `name`, `tnved`, `raw_material_id`, `limit_kg`, `used_kg`, `remaining_kg`, `match_reason` bo‘ladi.
- Foydalanuvchi tasdiqlagach, kirim `permit_id` bilan saqlanadi; tanlangan qatorning `raw_material_id`si kirim materialiga mos bo‘lishi kerak. Mos kelmasa UI qatorni qayta tanlashni yoki `permit_materials.raw_material_id`ni tuzatishni taklif qiladi — bu tekshiruv **TAXMIN**, biznes tasdiqlashi kerak.
- Bir nechta nomzod bo‘lsa, UI hammasini ko‘rsatadi; “eng yaxshi”ni jimgina tanlash taqiqlanadi.
- Nomzod topilmasa — qo‘lda tanlash yoki `permit_materials.raw_material_id`ni katalogga bog‘lash.

**Saqlash:** alohida `permit_material_id` ustuni hozircha kiritilmaydi; limit `permit_id + raw_material_id` kesimida jamlanadi. Agar kelajakda qator darajasidagi audit kerak bo‘lsa, `material_incomes.permit_material_id` nullable ustuni qo‘shiladi — **TAXMIN**.

### 2A.6 O‘tish: eski 51 kirimni biriktirish

1. 016 qo‘llangach barcha mavjud `material_incomes.permit_id` null bo‘ladi; eski `permit_number` matni ham ko‘p holatda null (1.4 audit).
2. Yangi allocator `permit_id IS NULL` lotni qabul qilmaydi (`PERMIT_NOT_ASSIGNED`).
3. `PermitMappingScreen` 51 kirimni ko‘rsatadi: sana, deklaratsiya raqami, material, kg, eski `permit_number`. Foydalanuvchi ruxsatnoma va qatorni tanlaydi, `raw_material_id`ni tasdiqlaydi.
4. API: `GET /api/material-incomes/unmapped-permit` va `PUT /api/material-incomes/<id>/permit`.
5. Progress `0/51` ko‘rinadi. **17-qadam (allocatorni yoqish) faqat 51/51 biriktirilgach bajariladi (2A.9: 16 → 17 gate).** Agar biror kirimni biriktirishning iloji bo‘lmasa, biznes yozma istisno ro‘yxatini berishi kerak; aks holda switch bloklanadi — **TAXMIN**.
6. 016dan keyin yaratilgan yangi kirimlarda `permit_id` majburiy; faqat legacy qatorlar vaqtincha null bo‘lishi mumkin.
7. Biriktirish allocatorni yoqishdan oldingi mapping gate’ini almashtirmaydi; 51/51 kirim va kerakli permit/material/product mappinglari to‘liq bo‘lishi shart (2A.4).

### 2A.7 UI

**Ruxsatnomalar ekrani (yangi):**

- Ro‘yxat: `permit_number`, `permit_date`, `valid_until`, qatorlar/mahsulotlar soni va ochiq exhaustion alert holati.
- Qo‘shish/tahrirlash: sarlavha maydonlari + `permit_materials` qatorlari jadvali (`line_no`, `name`, `tnved`, `net_kg`, `value_usd`, `section`, `raw_material_id`) + `permit_products` multi-select + `contract_ids` + `notes`.
- Limit/sarflangan/qoldiq: har material bo‘yicha limit va allocation asosidagi qoldiq; qoldiq 0 bo‘lsa ochiq exhaustion alert ko‘rsatiladi va tasdiqlanadi.
- O‘chirish: bog‘langan `material_incomes` bo‘lsa 409.

**Kirim dialogi (`FE/lib/screens/materials_screen.dart:102-190`):**

- Mavjud `Deklaratsiya raqami`, `Ruxsatnoma`, `Sana` maydonlariga qo‘shimcha `permit_id` tanlash.
- Ruxsatnoma tanlangach, TNVED/nom bo‘yicha qator taklifi; foydalanuvchi tasdiqlaydi.
- Permit-material limiti, allocation asosidagi sarf va qoldiq ko‘rsatiladi; qoldiq 0 bo‘lsa ruxsatnoma bo‘yicha ochiq alert ko‘rinadi.
- `permit_id` bo‘sh bo‘lsa, yangi kirim saqlanmaydi (legacy mapping bundan mustasno).

**Boshqa ekranlar:**

- `PermitDetailScreen` — limit/sarflangan/qoldiq, bog‘langan kirimlar, mahsulotlar.
- `PermitMappingScreen` — 51 legacy kirim; progress va “keyingisini biriktirish”.
- Kamomad dialogida ruxsatnoma raqami ustuni (5.5).
- Siryolar ro‘yxatida `permit_id` yo‘q kirimlar uchun “Ruxsatnoma biriktirilmagan: N” banneri.

### 2A.8 Misol ma’lumotlar va testlar

**Misol ruxsatnoma:**

| Maydon | Qiymat |
|---|---|
| `permit_number` | `RC20260002161` |
| `permit_date` | `2026-06-10` |
| `valid_until` | `2027-06-09` |
| `contract_ids` | misolda berilmagan; testda `'{}'` |
| `notes` | misolda berilmagan |

**Misol deklaratsiyasi:** `26003/24.06.2026/0052666` (`material_incomes.doc_number`).

| `line_no` | `name` | `tnved` | `net_kg` (limit) | Kirim, kg | Qoldiq, kg | `section` | Ogohlantirish |
|---|---|---|---|---|---|---|---|
| 1 | Nouracid | `3823120000` | 4320 | 1700 | 2620 | `import` | yo‘q |
| 2 | Purox S | `2916310000` | 630 | 625 | 5 | `import` | yo‘q |
| 3 | zaytun moyi | `1509900000` | 120 | 120 | 0 | `import` | yo‘q |

`permit_date`/`valid_until` UI formatida: `10.06.2026 – 09.06.2027`. `raw_material_id` qiymatlari mavjud `raw_materials` katalogidan olinadi; misolda aniq ID berilmagan. `permit_products`ga test buyurtmasining barcodelari qo‘shiladi; aniq barcode misolda berilmagan — **TAXMIN**. PT10 fixture’ida `income_date=2026-06-24` (deklaratsiya sanasi) va `order_date=2026-06-24` ishlatiladi; buyurtma sanasi misolda berilmagan — **TAXMIN**. Haqiqiy ombor qabul sanasi 2A.10/Q13 ochiq savoli.

**Testlar (PT1–PT14; 1.2 dagi P1–P10 kamchiliklar bilan aralashtirmaslik uchun):**

| # | Senariy | Kutilgan natija |
|---|---|---|
| PT1 | Ruxsatnoma faqat A mahsulotiga biriktirilgan; B talab qiladi | B uchun `PERMIT_NOT_MAPPED_TO_PRODUCT`; lot sarflanmaydi |
| PT2 | Ruxsatnoma A va B ga biriktirilgan; A 60 kg, B 40 kg, umumiy lot 100 kg | Ikkala allocation yig‘indisi 100 kg; qoldiq manfiy emas |
| PT3 | `income_date < permit_date`, `income_date > valid_until` yoki `valid_until` null | Lot FIFO’ga kirmaydi; `PERMIT_EXPIRED` |
| PT4 | `income_date > order_date` | Lot kirmaydi; `INCOME_AFTER_ORDER_DATE` |
| PT5 | `permit_id IS NULL` | Lot kirmaydi; `PERMIT_NOT_ASSIGNED` |
| PT6 | Permit-material qoldig‘i 0 ga yetadi | Ochiq `permit_material_alerts` yozuvi; keyingi sarf shu qatordan olinmaydi |
| PT7 | Bitta mahsulotga mos birinchi ruxsatnoma tugagan, ikkinchisida shu material qoldig‘i bor | FIFO ikkinchi ruxsatnoma lotlaridan davom etadi; allocation permit doirasida qoladi |
| PT8 | Bir xil TNVED ikki qatorda | Taklif ikkalasi; avtomatik tanlanmaydi; foydalanuvchi tasdiqlaydi |
| PT9 | Ikki parallel hisoblash bir lotdan | `FOR UPDATE` navbat; overspend yo‘q; deadlock yo‘q |
| PT10 | Yuqoridagi RC20260002161 misoli | 1700/4320, 625/630, 120/120; qoldiq 2620/5/0; zaytun moyi qatori uchun ochiq exhaustion alert |
| PT11 | Kirim yig‘indisi + yangi kirim limitga teng yoki oshadi | Teng bo‘lsa biriktirish muvaffaqiyatli; oshsa `409 PERMIT_LIMIT_EXCEEDED`, DB yozuvi yo‘q |
| PT12 | `income_date` `permit_date..valid_until` tashqarisida yoki `valid_until` null | `409 PERMIT_EXPIRED`; `permit_id` o‘zgarmaydi |
| PT13 | Mahsulotning `qty_pcs`, `net_kg` yoki `value_usd` yig‘indisi permit mahsulot limitidan oshadi | `PERMIT_PRODUCT_LIMIT_EXCEEDED`; bloklash/ogohlantirish xatti-harakati biznes qarorigacha ochiq |
| PT14 | Bitta xom ashyo ikki mahsulotda, faqat ulardan biri permit’da bor | Faqat barcode’i `permit_products`da mos kelgan mahsulotning ruxsatnomasi tanlanadi |

**Qo‘shimcha:** PT6 da alert tasdiqlashdan oldin ikkinchi ochiq alert dublikat yozilmaydi. PT10 da `income_date` ruxsatnoma davri ichida bo‘lishi kerak; haqiqiy qabul sanasi bo‘yicha 2A.10/Q13 ochiq savoli saqlanadi.

### 2A.9 Qadamlar 14–18 (yakuniy tartib)

> **Gate:** 16-qadam (51/51 mapping) tugamaguncha 17-qadam (permit-aware allocator) yoqilmaydi; 17 tugamaguncha 18 (allocation backfill) boshlanmaydi. Yangi allocator `permit_id IS NULL` kirimni qabul qilmaydi, shuning uchun legacy mapping — texnik old shart, keyinga qoldiriladigan ish emas.

| # | Qadam | Fayl(lar) | Natija / tekshiruv | Keyingi qadam uchun gate |
|---|---|---|---|---|
| 14 | `016_customs_permits.sql` | `BE/migrations/016_customs_permits.sql` | `customs_permits`, `permit_materials`, `permit_products`, `material_incomes.permit_id`; `permit_number` UNIQUE; branch’da qo‘llanadi; `SELECT COUNT(*) FROM material_incomes WHERE permit_id IS NULL` = 51 (legacy; 1.4 bo‘yicha **TAXMIN**) | 15 va 16 dan oldin bajarilgan bo‘lishi shart |
| 15 | Ruxsatnoma CRUD API + UI va 017 sxema kengaytmasi (reja) | `BE/migrations/017_permit_product_limits.sql` (reja), `BE/lib/server.dart`, `FE/lib/screens/customs_permits_screen.dart`, `FE/lib/screens/permit_detail_screen.dart` | 017 `permit_products`ga nom/TNVED va `qty_pcs`, `net_kg`, `value_usd` qo‘shishni rejalashtiradi; SQL hozir yozilmaydi. CRUD, kirim limit/sana tekshiruvi, mahsulot limitlari va GTD 44 taklifi | Mahsulot limit tekshiruvi yoqilishidan oldin 017 qo‘llangan va ma’lumotlar to‘ldirilgan bo‘lishi kerak |
| 16 | Legacy 51 kirimni biriktirish + deklaratsiya qatorini moslash | `BE/lib/server.dart`, `FE/lib/screens/permit_mapping_screen.dart`, `FE/lib/screens/materials_screen.dart` | 51/51 `permit_id`; `PUT /api/material-incomes/<id>/permit` limitni `<=` bilan va sanani tekshiradi; buzilsa 409, yozuv yo‘q; TNVED/nom taklifi + foydalanuvchi tasdig‘i; `permit_id IS NULL` = 0 | **17 uchun qat’iy gate** |
| 17 | Permit-aware allocator + `calculate-expenses` | `BE/lib/services/fifo_allocator.dart`, `BE/lib/server.dart` | 2A.4 gate’lari; permit/product/material mosligi; kirim limiti `<=` va davr tekshiruvi; FIFO `income_date ASC, id ASC`; mahsulot `qty_pcs`/`net_kg`/`value_usd` limit tekshiruvi, oshsa `PERMIT_PRODUCT_LIMIT_EXCEEDED` (blok/ogohlantirish qarori ochiq); exhaustion alerti | 18 dan oldin; mahsulot-limit oqimi uchun 017 va biznes qarori shart |
| 18 | Testlar + allocation backfill | `BE/test/fifo_allocator_test.dart`, `BE/tool/backfill_expense_allocations.dart` | PT1–PT14, T1–T22; dry-run/apply; `legacy_unallocated`; 6.6 verification; 6.3 old sharti | Yakuniy |

**Tartib qat’iy:** 14 → 15 → 16 → 17 → 18. 15 va 16 parallel tayyorlanishi mumkin, lekin 17 dan oldin ikkalasi ham tugashi shart. 2A.6 dagi 51/51 mapping 16-qadamning bir qismi; u tugamaguncha 17 yoqilmaydi.

**7.1 dagi 1–13 bilan bog‘lanish:** 1 (015) 14 dan oldin; 2 (sof FIFO funksiyasi) 17 uchun tayyorlov; 3 (`calculate-expenses`ning yangi kontrakti) 17 ichida; 12 (backfill) 18 ichida; 4–11 va 13 qadamlar 15–17 bilan parallel tayyorlanishi mumkin, lekin 17 switch gate’iga bo‘ysunadi.

### 2A.10 `income_date` — ochiq savol

Hozir UI’da maydon “Sana” deb nomlangan (`FE/lib/screens/materials_screen.dart:155`), DB’da `income_date DATE DEFAULT CURRENT_DATE` (`BE/lib/server.dart:1072`), lekin uning ma’nosi hujjatlashtirilmagan. Ikki talqin bor:

- **Tavsiya:** haqiqiy ombor qabul sanasi. FIFO va ruxsatnoma amal qilish muddati shu sanaga tayanishi kerak.
- Muqobil: deklaratsiya/bojxona rasmiylashtirish sanasi. Kech qabul qilingan yuklarda FIFO va `valid_until` tekshiruvi noto‘g‘ri bo‘lishi mumkin.

**Ochiq savol:** Q13 (7.3). Qaror qabul qilinmaguncha test fixture’da deklaratsiya sanasi ishlatiladi; bu **TAXMIN**. Tavsiya — haqiqiy ombor qabul sanasi; UI yorlig‘ini “Ombor qabul sanasi”ga o‘zgartirish keyingi qadamda ko‘rib chiqiladi.

---

## 3. Allocator va `calculate-expenses`

### 3.1 Sof funksiya

**Fayl (taklif):** `BE/lib/services/fifo_allocator.dart`

```dart
class IncomeLot {
  final int id;
  final String? docNumber;
  final int permitId;
  final String permitNumber;
  final DateTime incomeDate;
  final DateTime? permitDate;
  final DateTime? permitValidUntil;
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
/// Kirimlar oldindan ruxsatnoma/mahsulot bo'yicha filtrlangan va FIFO tartibida beriladi.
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
-- 1) Bitta (material, mahsulot) uchun mos lotlarni id ASC tartibida qulflash
SELECT i.id
FROM material_incomes i
JOIN customs_permits p ON p.id = i.permit_id
WHERE i.raw_material_id = $1
  AND i.permit_id IS NOT NULL
  AND i.income_date IS NOT NULL
  AND i.income_date <= $2::date
  AND p.permit_date <= i.income_date
  AND i.income_date <= p.valid_until
  AND EXISTS (
    SELECT 1
    FROM permit_products pp
    WHERE pp.permit_id = p.id
      AND pp.product_barcode = $3
  )
ORDER BY i.id ASC
FOR UPDATE OF i;

-- 2) Qulflangan lotlarning qoldig'ini o'qish; FIFO saralash Dartda
SELECT
  i.id,
  i.doc_number,
  i.permit_id,
  COALESCE(p.permit_number, i.permit_number) AS permit_number,
  p.valid_until,
  i.income_date,
  (i.netto_kg * 1000000)::bigint AS netto_mg,
  COALESCE((
    SELECT SUM(a.quantity_mg)
    FROM material_expense_allocations a
    WHERE a.material_income_id = i.id
  ), 0)::bigint AS allocated_mg
FROM material_incomes i
JOIN customs_permits p ON p.id = i.permit_id
WHERE i.raw_material_id = $1
  AND i.permit_id IS NOT NULL
  AND i.income_date IS NOT NULL
  AND i.income_date <= $2::date
  AND p.permit_date <= i.income_date
  AND i.income_date <= p.valid_until
  AND EXISTS (
    SELECT 1
    FROM permit_products pp
    WHERE pp.permit_id = p.id
      AND pp.product_barcode = $3
  )
ORDER BY i.income_date ASC, i.created_at ASC, i.id ASC;
```

**Qulf tartibi:** birinchi so‘rov lotlarni doim `id ASC` bo‘yicha qulflaydi; ikkinchi so‘rov faqat o‘qiydi va FIFO uchun `income_date, created_at, id` bo‘yicha saralaydi. `permit_id IS NULL`, `income_date IS NULL`, `income_date < permit_date`, `income_date > valid_until` yoki `valid_until` null lotlar FIFO’ga kirmaydi. `FOR UPDATE` bilan correlated subquery ishlatilmaydi; qulf va o‘qish ajratilgani uchun PostgreSQL versiyasiga bog‘liq cheklov ham yo‘q.

**Bir lot — bir nechta mahsulot:** `permit_products` bir ruxsatnomani bir nechta mahsulotga bog‘lashi mumkin. 3.4 da lotlar bir marta o‘qiladi va umumiy `extraAllocatedMg` xaritasi orqali boshqariladi; shu sababli bir mahsulot sarflagani ikkinchisining qoldig‘ini ham kamaytiradi.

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

Bitta buyurtmada bir xil xom ashyo bir nechta mahsulotda ishlatilishi mumkin. Ruxsatnoma modelida ehtiyoj **`(product_barcode, raw_material_id)` juftligi** kesimida yig‘iladi: har bir juftlik uchun ruxsatnoma va mahsulot mosligi alohida tekshiriladi. Keyin har bir mahsulot qatori uchun alohida rasxod yoziladi.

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

Eslatma: `order_items`da bir xil barcode bir nechta qatorda bo‘lsa, `SUM` bilan birlashtiriladi. Har bir qator `(barcode, raw_material_id)` juftligi; ruxsatnoma filtri 3.2/3.4 da qo‘llanadi. Bu hozirgi `calculate-expenses`ning har qatorni alohida hisoblashidan farq qiladi, lekin aniqroq va deterministik. **TAXMIN:** eski ma’lumotlarda dublikat barcode bormi — dry-run tekshiradi.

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

      needs = SELECT ... (3.3) -- (barcode, raw_material_id) juftliklari
      pairs = aggregate needs by (raw_material_id, barcode)
      materialIds = distinct pairs.raw_material_id
      barcodes = distinct pairs.barcode

      shortages = []
      plans = {}
      extraAllocatedMg = {}   -- pairlar orasida umumiy lot qoldig'i

      -- 1) barcha mos lotlarni bitta so'rovda, global id ASC tartibida qulflash
      lock ids = SELECT DISTINCT i.id
                 FROM material_incomes i
                 JOIN customs_permits p ON p.id = i.permit_id
                 WHERE i.raw_material_id = ANY(materialIds)
                   AND i.permit_id IS NOT NULL
                    AND i.income_date IS NOT NULL
                    AND i.income_date <= orderDate
                    AND p.permit_date <= i.income_date
                    AND i.income_date <= p.valid_until
                   AND EXISTS (
                     SELECT 1 FROM permit_products pp
                     WHERE pp.permit_id = p.id
                       AND pp.product_barcode = ANY(barcodes)
                   )
                 ORDER BY i.id ASC
                 FOR UPDATE OF i

      -- 2) qulflardan keyin eski qatorlarni o'chirish (tartib: orders -> incomes -> expenses)
      DELETE allocations for this order's expenses
      DELETE material_expenses WHERE order_id = orderId

      -- 3) qulflangan lotlarni bir marta o'qish; har lotda mos barcodelar ro'yxati
      lotsByMaterial = SELECT
          i.id, i.doc_number, i.permit_id,
          p.permit_number, p.valid_until, i.income_date,
          (i.netto_kg * 1000000)::bigint AS netto_mg,
          DB_ALLOCATED_MG(i.id) AS allocated_mg,
          array_agg(pp.product_barcode) AS eligible_barcodes
        FROM material_incomes i
        JOIN customs_permits p ON p.id = i.permit_id
        JOIN permit_products pp ON pp.permit_id = p.id
        WHERE i.raw_material_id = ANY(materialIds)
          AND i.permit_id IS NOT NULL
          AND i.income_date IS NOT NULL
          AND i.income_date <= orderDate
          AND p.permit_date <= i.income_date
          AND i.income_date <= p.valid_until
          AND pp.product_barcode = ANY(barcodes)
        GROUP BY i.id, p.id
        ORDER BY i.income_date ASC, i.created_at ASC, i.id ASC

      -- 4) har bir juftlik uchun FIFO; lot qoldig'i umumiy xaritada
      for pair in pairs sorted by (raw_material_id, barcode):
        eligibleLots = lotsByMaterial[pair.materialId]
          .where(lot.eligible_barcodes contains pair.barcode)
          .map(lot => lot.withAlreadyAllocated(
              lot.allocated_mg + extraAllocatedMg[lot.id]))
          .sorted by (income_date, created_at, id)

        plan = allocateFifo(eligibleLots, pair.requiredMg)
        if not plan.isComplete:
          shortages.add({
            raw_material_id, materialName, product_barcode,
            requiredMg, availableMg, missingMg,
            permit_numbers: distinct eligibleLots.permitNumber,
            eligibleLots: eligibleLots with available > 0,
            reason: ...
          })
        else:
          plans[pair] = plan
          for chunk in plan.chunks:
            extraAllocatedMg[chunk.incomeId] += chunk.takenMg

      if shortages.isNotEmpty:
        THROW InsufficientMaterial(shortages) -- runTx rollback

      -- 5) reja bo'yicha yozish; har juftlik o'z expense qatorini oladi
      for pair in pairs sorted by (raw_material_id, barcode):
        expenseId = INSERT material_expenses
                      (order_id, raw_material_id, product_barcode,
                       quantity_kg = pair.requiredMg/1e6)
                    RETURNING id
        for chunk in plans[pair].chunks:
          INSERT material_expense_allocations
            (expense_id, material_income_id, quantity_mg)

      warnings = checkPermitLimits(permitIds in plans)  -- bloklamaydi
      return {expense_records, allocation_records, total_allocated_kg,
              permit_limit_warnings: warnings}
  finally:
    conn.close()
```

Amaliy eslatma: request body tranzaksiya boshlanishidan oldin bir marta o‘qiladi; `runTx` ichida `request.readAsString()` chaqirilmaydi.

Muhim nuqta: **kamomad aniqlanganda hech qanday `INSERT` qilinmaydi.** Hamma juftliklar uchun reja tuzilib, kamomadlar to‘liq yig‘ilgach, agar kamomad bo‘lsa tranzaksiya throw bilan rollback bo‘ladi. Eski rasxodlar ham, allocation’lar ham o‘z holida qoladi. Ruxsatnoma limiti oshgan bo‘lsa ham bu bloklovchi xato emas: `permit_limit_warnings` qaytadi va yozuv saqlanadi.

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
  "total_allocated_kg": 123.456,
  "permit_limit_warnings": []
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
      "product_barcode": "2000000001",
      "required_kg": 12.345,
      "available_kg": 10.000,
      "missing_kg": 2.345,
      "reason": "INSUFFICIENT_BALANCE",
      "permit_numbers": ["RC20260002161"],
      "eligible_incomes": [
        {
          "id": 41,
          "doc_number": "DEK-2025-001",
          "permit_id": 7,
          "permit_number": "RC20260002161",
          "valid_until": "2027-06-09",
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
- `PERMIT_NOT_ASSIGNED` — kirim bor, lekin `permit_id` null; yangi allocator qabul qilmaydi;
- `PERMIT_NOT_MAPPED_TO_PRODUCT` — ruxsatnoma bu mahsulotga biriktirilmagan (`permit_products`);
- `PERMIT_EXPIRED` — kirim `income_date` ruxsatnoma `permit_date..valid_until` oralig‘idan tashqarida yoki `valid_until` null;
- `INCOME_AFTER_ORDER_DATE` — kirim bor, lekin hammasi buyurtma sanasidan keyin;
- `INCOME_DATE_NULL` — kirim bor, lekin `income_date` yo‘q; FIFO’ga kirmaydi;
- `INSUFFICIENT_BALANCE` — mos kirimlar bor, lekin qoldiq yetmaydi.

Kamomad xabarida har bir mos kirimning `permit_number`i va `permit_numbers` ro‘yxati bo‘ladi; foydalanuvchi qaysi ruxsatnoma yetishmayotganini darhol ko‘radi.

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
2. **Kirim qatorlari qulfi:** barcha kerakli `material_incomes` qatorlari **bitta so‘rovda** `WHERE i.raw_material_id = ANY($1) AND i.permit_id IS NOT NULL` va `ORDER BY i.id ASC` bilan `FOR UPDATE` qilinadi; qulfdan oldin `customs_permits` va `permit_products` bo‘yicha moslik tekshiriladi. Bu qulf tartibi FIFO saralashidan (`income_date, created_at, id`) mustaqil; FIFO faqat qulflangandan keyin Dartda saralanadi.
3. **Global tartib:** `orders` → `material_incomes` (`id ASC`) → `material_expenses` (`id ASC`). Eski `material_expenses` qatorlari faqat kirim qulflaridan keyin o‘chiriladi (3.4). Barcha hisoblashlar shu tartibda qulflaydi, shuning uchun ikki parallel hisoblash bir xil kirim qatorlarida uchrashsa, biri ikkinchisini kutadi; deadlock tsikli hosil bo‘lmaydi.
4. **Bir vaqtda ikki hisoblash:** ikki xil buyurtma bir xil kirimdan foydalansa, ular `material_incomes` qatorlarida navbatlashadi; qoldiq ikki marta sarflanmaydi. Bir buyurtma uchun ikki hisoblash `orders` qatorida navbatlashadi.
5. **`income_date` null:** bunday lotlar qulflanmaydi va FIFO’ga kirmaydi; ular hech qanday allocation olmaydi.
6. **Backfill bilan to‘qnashuv:** backfill global advisory lock oladi va maintenance oynasida bajariladi (6-bo‘lim). Oddiy `calculate-expenses` bilan bir vaqtda ishlamasligi kerak.
7. **Ruxsatnoma ma’lumotnomasi:** `customs_permits`/`permit_products` allocation paytida o‘zgarsa, reja eskirishi mumkin. 4.5 qoidalari allocation bor ruxsatnoma mappingini o‘zgartirishni 409 bilan bloklaydi; agar parallel tahrir qo‘llansa, `FOR SHARE` bilan qulflash kerak — **TAXMIN**.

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
| T7 | Bir material ikki mahsulotda: 30 kg + 40 kg | Har juftlik alohida; umumiy lot qoldig‘i 70 kg dan oshmaydi; har mahsulotga alohida expense |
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
| T19 | `permit_id` null kirim | FIFO’ga kirmaydi; `PERMIT_NOT_ASSIGNED` |
| T20 | `income_date < permit_date`, `income_date > valid_until` yoki `valid_until` null | Lot kirmaydi; `PERMIT_EXPIRED` |
| T21 | Ruxsatnoma buyurtma mahsulotiga biriktirilmagan | Lot kirmaydi; `PERMIT_NOT_MAPPED_TO_PRODUCT` |
| T22 | Permit-material qoldig‘i tugaydi | Alert ochiladi; keyingi rasxod shu qatordan yozilmaydi; mos boshqa permit bo‘lmasa `PERMIT_EXHAUSTED` |

Testlar sof funksiya uchun `BE/test/fifo_allocator_test.dart`, API uchun `BE/tool/test_material_allocations_api.dart`da bo‘ladi.

### 3.9 Chekka holatlar va qarorlar

| Holat | Qaror |
|---|---|
| `material_incomes.income_date` null | FIFO’ga kirmaydi; Siryolar’da “Sanasi yo‘q kirimlar: N” ogohlantirishi; qo‘lda tuzatish tavsiya etiladi |
| `netto_kg <= 0` | Lot hisobga olinmaydi; `data_warnings`ga yoziladi |
| `grams_per_unit <= 0` | Birikma hisobga olinmaydi; log/ogohlantirish |
| `qty * mgPerUnit` `BIGINT` chegarasidan oshadi | 400 `INVALID_QUANTITY`; real ma’lumotda kutilmaydi, lekin guard qo‘yiladi |
| `order_date` null | `created_at` ishlatiladi; ikkalasi null bo‘lsa 400 `ORDER_DATE_MISSING` |
| `permit_id` null (legacy yoki yangi) | FIFO’ga kirmaydi; `PERMIT_NOT_ASSIGNED`; 2A.6 mapping tugamaguncha yangi allocator yoqilmaydi |
| Ruxsatnoma mahsulotga biriktirilmagan | FIFO’ga kirmaydi; `PERMIT_NOT_MAPPED_TO_PRODUCT`; `permit_products` to‘ldiriladi |
| Ruxsatnoma muddati mos emas | `income_date < permit_date`, `income_date > valid_until` yoki `valid_until` null; lot kirmaydi; `PERMIT_EXPIRED` |
| `valid_until` null | Lot FIFO’ga kirmaydi; `PERMIT_EXPIRED` (“amal qilish muddati yo‘q”) sifatida ko‘rsatiladi; UI tuzatishga yo‘naltiradi |
| Bir ruxsatnomada bir xil `raw_material_id`li bir nechta qator | Limit uchun `SUM(net_kg)` bilan jamlanadi; alohida qatorlar saqlanadi |
| Permit-material qoldig‘i 0 | Ochiq alert yoziladi; yangi allocation boshqa mos permitdan yoki `PERMIT_EXHAUSTED` |
| Bir xil TNVEDli bir nechta ruxsatnoma qatori | Avtomatik tanlanmaydi; taklif + foydalanuvchi tasdig‘i (2A.5) |
| Allocation bor lotdan `permit_id`ni olib tashlash | 409 `INCOME_PERMIT_HAS_ALLOCATIONS`; mapping saqlanadi |
| Bir xil `doc_number`li ikki kirim | Bu normal; bog‘lanish `id` orqali, `doc_number` bo‘yicha emas |
| `permit_number` matni va `permit_id` mos emas | Kanonik `customs_permits.permit_number` ko‘rsatiladi; `material_incomes.permit_number` legacy/display |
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
      "permit_id": 7,
      "permit_number": "RC20260002161",
      "permit_valid_until": "2027-06-09",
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
    "null_income_date_count": 0,
    "unmapped_permit_count": 0
  }
}
```

`meta.unallocated_expense_rows` — allocation’siz qolgan `material_expenses` qatorlari soni. Backfillgacha bu 18 520 bo‘lishi mumkin; backfilldan keyin ham legacy qatorlar qolishi mumkin, shuning uchun 0 shart emas. `meta.null_income_date_count` — `income_date` null kirimlar soni; `meta.unmapped_permit_count` — `permit_id` null kirimlar soni. Siryolar’da “Sanasi yo‘q kirimlar: N” va “Ruxsatnoma biriktirilmagan: N” bannerlari uchun ishlatiladi.

`fifo_eligible` — bazaviy ko‘rsatkich: `income_date`, `permit_id` va `valid_until` mavjudligi. Buyurtma/mahsulot mosligi (`permit_products`) har buyurtma uchun 3.2/3.4 da alohida tekshiriladi.

SQL asosi:

```sql
SELECT
  i.id,
  i.raw_material_id,
  r.name,
  r.code,
  i.doc_number,
  i.permit_id,
  COALESCE(p.permit_number, i.permit_number) AS permit_number,
  p.valid_until AS permit_valid_until,
  i.income_date,
  (i.income_date IS NOT NULL AND i.permit_id IS NOT NULL AND p.valid_until IS NOT NULL) AS fifo_eligible,
  i.netto_kg,
  COALESCE(SUM(a.quantity_mg), 0) AS allocated_mg,
  (i.netto_kg * 1000000)::bigint AS netto_mg,
  (i.netto_kg * 1000000)::bigint - COALESCE(SUM(a.quantity_mg), 0) AS remaining_mg
FROM material_incomes i
JOIN raw_materials r ON r.id = i.raw_material_id
LEFT JOIN customs_permits p ON p.id = i.permit_id
LEFT JOIN material_expense_allocations a ON a.material_income_id = i.id
WHERE ($1::int IS NULL OR i.raw_material_id = $1)
GROUP BY i.id, r.id, p.id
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
  COUNT(*) FILTER (WHERE i.income_date IS NULL) AS null_income_date_count,
  COUNT(*) FILTER (WHERE i.permit_id IS NULL) AS unmapped_permit_count
FROM material_incomes i
WHERE ($1::int IS NULL OR i.raw_material_id = $1);
```

### 4.1A Ruxsatnomalar API va limit ko‘rinishi

**Endpoints:**

| Metod | Yo‘l | Vazifa |
|---|---|---|
| `GET` | `/api/customs-permits` | Ro‘yxat: raqam, sanalar, qatorlar/mahsulotlar soni, bog‘langan kirimlar, limit oshgan qatorlar |
| `GET` | `/api/customs-permits/<id>` | Sarlavha + `permit_materials` + `permit_products` + hisoblangan limit/sarf/qoldiq |
| `POST` | `/api/customs-permits` | Yaratish: sarlavha, qatorlar, mahsulot barcodelari bitta tranzaksiyada |
| `PUT` | `/api/customs-permits/<id>` | Tahrirlash; 4.5 dagi bloklash qoidalari |
| `PUT` | `/api/material-incomes/<id>/permit` | Permit/material limitini `SUM(netto_kg) + yangi kirim <= SUM(permit_materials.net_kg)` bilan hamda `income_date` davrini tekshirish; xatoda 409 va yozuvsiz |
| `DELETE` | `/api/customs-permits/<id>` | Bog‘langan kirim bo‘lsa 409 `PERMIT_HAS_INCOMES` |
| `GET` | `/api/customs-permits/<id>/limits` | Har material bo‘yicha limit, `quantity_mg` asosidagi sarf/qoldiq va map qilinmagan qatorlar |
| `POST` | `/api/customs-permits/<id>/suggest-lines` | Deklaratsiya qatoriga mos `permit_materials` nomzodlari (2A.5) |

**Yaratish/tahrirlash tanasi:**

```json
{
  "permit_number": "RC20260002161",
  "permit_date": "2026-06-10",
  "valid_until": "2027-06-09",
  "contract_ids": [],
  "notes": null,
  "materials": [
    {
      "line_no": 1,
      "name": "Nouracid",
      "tnved": "3823120000",
      "net_kg": 4320,
      "value_usd": null,
      "section": "import",
      "raw_material_id": 12
    }
  ],
  "product_barcodes": ["2000000001"]
}
```

**Limit javobi:**

```json
{
  "permit_id": 7,
  "permit_number": "RC20260002161",
  "permit_date": "2026-06-10",
  "valid_until": "2027-06-09",
  "materials": [
    {
      "raw_material_id": 12,
      "material_name": "Nouracid",
      "line_nos": [1],
      "limit_kg": 4320.000,
      "income_kg": 1700.000,
      "remaining_kg": 2620.000,
      "over_kg": 0.000
    },
    {
      "raw_material_id": 13,
      "material_name": "Purox S",
      "line_nos": [2],
      "limit_kg": 630.000,
      "income_kg": 625.000,
      "remaining_kg": 5.000,
      "over_kg": 0.000
    },
    {
      "raw_material_id": 14,
      "material_name": "zaytun moyi",
      "line_nos": [3],
      "limit_kg": 120.000,
      "income_kg": 120.000,
      "remaining_kg": 0.000,
      "over_kg": 0.000
    }
  ],
  "unmapped_lines": [
    {"line_no": 4, "name": "TNVED bo‘yicha qator", "tnved": "0000000000", "net_kg": 10.000}
  ],
  "warnings": []
}
```

**Hisoblash qoidasi:** limit `permit_materials.net_kg`; ishlatilgan miqdor — shu `permit_id`ga tegishli kirimlar orqali `material_expense_allocations.quantity_mg` yig‘indisi (`BIGINT`, mg). `raw_material_id` null qatorlar allocator gate’idan o‘tmaydi. Qoldiq 0 bo‘lsa 2A.4 dagi alert yaratiladi; `over_kg`/`PERMIT_LIMIT_EXCEEDED` qoidasi bekor qilingan.

**Validatsiya:**

- `permit_number` bo‘sh emas va unikal;
- `line_no` shu ruxsatnoma ichida unikal, musbat;
- `section` — `import` yoki `local`;
- `net_kg >= 0`; `value_usd` null yoki `>= 0`;
- `raw_material_id` berilgan bo‘lsa, `raw_materials`da mavjud;
- `product_barcodes` bo‘sh bo‘lishi mumkin, lekin bo‘sh bo‘lsa UI “ruxsatnoma hech qaysi mahsulotga ishlamaydi” deb ogohlantiradi;
- `valid_until` null yoki `income_date` ruxsatnoma davridan tashqarida bo‘lsa lot `PERMIT_EXPIRED` bilan allocatorga kirmaydi (2A.4).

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
    "permit_id": 7,
    "permit_number": "RC20260002161",
    "permit_valid_until": "2027-06-09",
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
          "permit_id": 7,
          "permit_number": "RC20260002161",
          "permit_valid_until": "2027-06-09",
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
          "permit_id": 7,
          "permit_number": "RC20260002161",
          "permit_valid_until": "2027-06-09",
          "income_date": "2025-01-10",
          "quantity_kg": 6.0
        },
        {
          "material_income_id": 42,
          "doc_number": "DEK-2025-002",
          "permit_id": 8,
          "permit_number": "RC20260002162",
          "permit_valid_until": "2027-06-09",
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
| `PUT /api/material-incomes/<id>` (`BE/lib/server.dart:1221-1278`) | Material umumiy `total_income >= total_expense`ni tekshiradi | Qo‘shimcha: shu kirimning `allocated_mg`idan kichik `netto_kg`ga ruxsat yo‘q; allocation bor bo‘lsa `income_date` yoki `permit_id`ni o‘zgartirish taqiqlanadi (409 `INCOME_HAS_ALLOCATIONS` / `INCOME_PERMIT_HAS_ALLOCATIONS`); `raw_material_id` bu endpointda o‘zgarmaydi |
| `DELETE /api/material-incomes/<id>` (`1280-1288`) | Hech narsa tekshirmaydi | Allocation bo‘lsa 409: “Avval shu deklaratsiyadan foydalangan rasxodlarni qayta hisoblang” |
| `DELETE /api/raw-materials-catalog/<id>` (`1152-1160`) | Hech narsa tekshirmaydi | Allocation bo‘lsa 409; FK `RESTRICT` buni DB darajasida ham ta’minlaydi |
| `PUT /api/product-materials/<id>` (`BE/lib/server.dart:1341-1369`) | Grammni o‘zgartiradi | Eski rasxodlarga ta’sir qilmaydi; keyingi qayta hisoblashda yangi gramm ishlatiladi. Bu 5.3da ko‘rsatiladi |
| `PUT /api/material-incomes/<id>/permit` (yangi) | — | Legacy kirimni ruxsatnomaga biriktiradi: `{ "permit_id": 7 }`. Allocation bor bo‘lsa 409 `INCOME_PERMIT_HAS_ALLOCATIONS`; `permit_id` faqat null bo‘lsa o‘rnatiladi (qayta biriktirish uchun avval qayta hisoblash) |
| `POST /api/customs-permits` (yangi) | — | `permit_number` unikal emas bo‘lsa 409 `PERMIT_NUMBER_EXISTS`; qatorlar/mahsulotlar bitta tranzaksiyada |
| `PUT /api/customs-permits/<id>` (yangi) | — | `valid_until` null qilinsa yoki mavjud allocation’lar `permit_date`/`valid_until` oralig‘idan chiqarilsa 409 `PERMIT_VALIDITY_HAS_ALLOCATIONS`; `permit_products`dan allocation ishlatgan barcode olib tashlansa 409 `PERMIT_PRODUCT_HAS_ALLOCATIONS`; `net_kg` ishlatilgan mg ekvivalentidan pastga tushirilsa 409 `PERMIT_LIMIT_BELOW_USED` |
| `DELETE /api/customs-permits/<id>` (yangi) | — | Bog‘langan `material_incomes` bo‘lsa 409 `PERMIT_HAS_INCOMES`; FK `RESTRICT` DB darajasida ham bloklaydi |

**Kirim saqlashda `permit_number`:** yangi kirimda `material_incomes.permit_number`ga qiymat yozilmaydi yoki `customs_permits.permit_number`dan avtomatik nusxalanadi; u faqat legacy/display. Kanonik qiymat har doim `permit_id` orqali olinadi. `permit_id`siz yangi kirim saqlash 400 `PERMIT_REQUIRED` (faqat 2A.6 legacy mapping endpointi bundan mustasno).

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
- `INCOME_PERMIT_HAS_ALLOCATIONS` (409) — allocation’li kirimning ruxsatnomasini o‘zgartirish
- `PERMIT_HAS_INCOMES` (409) — bog‘langan kirimlari bor ruxsatnomani o‘chirish
- `PERMIT_VALIDITY_HAS_ALLOCATIONS` (409) — mavjud allocation’larni qoplamaydigan `valid_until`
- `PERMIT_PRODUCT_HAS_ALLOCATIONS` (409) — allocation ishlatgan mahsulot barcode’ini ruxsatnomadan olib tashlash
- `PERMIT_NUMBER_EXISTS` (409) — `permit_number` unikal emas
- `PERMIT_REQUIRED` (400) — yangi kirimda `permit_id` yo‘q
- `PERMIT_LIMIT_EXCEEDED` (409) — shu permit/material uchun kirimlar yig‘indisi `permit_materials.net_kg`dan oshadi
- `PERMIT_EXPIRED` (409) — `income_date` ruxsatnoma davridan tashqarida yoki `valid_until` null
- `PERMIT_PRODUCT_LIMIT_EXCEEDED` — `permit_products` mahsulot limiti oshgan; HTTP bloklash yoki ogohlantirish qarori ochiq
- `PERMIT_LINE_NOT_MAPPED` (400) — tanlangan qatorning `raw_material_id`si katalogga bog‘lanmagan
- `MIGRATION_REQUIRED` (503) — `material_expense_allocations` yoki permit jadvallari topilmasa (server boot tekshiruvi)

Kamomad sabablari (`NO_INCOME`, `PERMIT_NOT_ASSIGNED`, `PERMIT_NOT_MAPPED_TO_PRODUCT`, `PERMIT_EXPIRED`, `INCOME_AFTER_ORDER_DATE`, `INCOME_DATE_NULL`, `INSUFFICIENT_BALANCE`) — allocator javobidagi 3.5 `reason` qiymatlari. Alohida, `PUT /api/material-incomes/<id>/permit` sana tekshiruvida `PERMIT_EXPIRED`ni HTTP 409 bilan qaytaradi; kirim limiti ham HTTP 409 `PERMIT_LIMIT_EXCEEDED` bo‘ladi.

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
   Deklaratsiya: DEK-2025-001 | Ruxsatnoma: RC20260002161
   Amal qiladi: 09.06.2027 gacha | Sana: 2025-01-10
   Qoldiq: 60.000 / 100.000 kg
   [████████░░░░░░] 60%
   ```
   Ruxsatnoma raqami chip ko‘rinishida; bosilganda `PermitDetailScreen` ochiladi.
3. `Qoldiq bor` filtri (Katalog’dagi `_stockOnly` kabi, `materials_screen.dart:260-285`).
4. `meta.unallocated_expense_rows > 0` bo‘lsa, ro‘yxat tepasida sariq banner:
   > “Eski rasxodlarning bir qismi deklaratsiyalarga bog‘lanmagan. Qoldiq noto‘g‘ri ko‘rinishi mumkin. Backfill yakunlanmaguncha ehtiyot bo‘ling.”
5. `meta.null_income_date_count > 0` bo‘lsa, alohida sariq banner: **“Sanasi yo‘q kirimlar: N”**. Banner bosilganda faqat `income_date IS NULL` kartalar ko‘rsatiladi; bunday kirimlar FIFO’da ishtirok etmasligi matnda yoziladi.
6. `meta.unmapped_permit_count > 0` bo‘lsa, qizil banner: **“Ruxsatnoma biriktirilmagan: N”** va `PermitMappingScreen`ga o‘tish tugmasi. Banner matni: “Bu kirimlar yangi rasxod hisoblashda ishtirok etmaydi. Avval ruxsatnoma biriktirilishi kerak.”
7. `permit_id` bor, lekin `permit_products` bo‘sh yoki mahsulot mosligi yo‘q kirimlar kartasida “Mahsulotga bog‘lanmagan ruxsatnoma” belgisi ko‘rsatiladi.
8. `permit_id` bor, lekin `valid_until` null bo‘lsa, kartada “Amal qilish muddati yo‘q” belgisi va `PermitDetailScreen`ga havola ko‘rsatiladi; bunday kirim FIFO’da ishtirok etmaydi.
9. Kartaga bosilganda `IncomeUsageScreen` (yangi fayl) ochiladi: deklaratsiya bo‘yicha barcha buyurtmalar va mahsulotlar (4.2 endpointi).

### 5.2 Material detail (Katalog > material)

**Fayl:** `FE/lib/screens/materials_screen.dart:430-492`.

Hozir `_groupedExpenses` buyurtma bo‘yicha kg jamlaydi (`474-492`). Yangi ko‘rinish:

- **Ruxsatnoma limitlari** bo‘limi: material bog‘langan har bir ruxsatnoma uchun `limit_kg / income_kg / remaining_kg`; `over_kg > 0` sariq. Manba — `GET /api/customs-permits/<id>/limits`, material bo‘yicha filtrlangan.
- **Deklaratsiyalar** bo‘limi: har kirim, ruxsatnoma raqami, qoldiq va progress.
- **Chiqim tafsiloti** bo‘limi: buyurtma bo‘yicha guruh; har buyurtma ostida mahsulotlar va kg; har mahsulot yonida deklaratsiya va ruxsatnoma raqami.
- “Qayta hisoblash” tugmasi shu yerda emas, buyurtma tarixida qoladi.

Ma’lumot manbai: `GET /api/material-incomes/balances?material_id=...` + `GET /api/material-incomes/<id>/usage` (yoki bitta jamlangan endpoint). Hozirgi `getMaterialExpenses` (`FE/lib/services/api_service.dart:403-409`) faqat expense beradi; uni allocation bilan boyitish kerak.

### 5.3 Buyurtma rasxodi

**Fayllar:** `FE/lib/widgets/expense_report_view.dart`, `FE/lib/screens/orders_history_screen.dart`.

1. `_ExpenseProductRow` (`expense_report_view.dart:190-265`) ostida:
   ```
   DEK-2025-001 / RC20260002161 — 6.000 kg
   DEK-2025-002 / RC20260002162 — 4.000 kg
   ```
   Har biri chip yoki kichik qator; ruxsatnoma chipi `PermitDetailScreen`ga olib boradi.
2. Material tile sarlavhasida `Deklaratsiyalar: 2 ta | Ruxsatnomalar: 2 ta` va umumiy kg.
3. `unallocated_kg > 0` bo‘lsa, qizil/sariq ikonka va “Eski rasxod — deklaratsiya bog‘lanmagan”.
4. `showExpenseCalculationDialog` (`268-397`) 409 xatosini tutadi va kamomad jadvalini ko‘rsatadi (5.5). Javobdagi `permit_limit_warnings` bo‘sh bo‘lmasa, hisoblash muvaffaqiyatli bo‘lsa ham sariq banner ko‘rsatiladi; yozuv bloklanmaydi (2A.4).

### 5.4 Dalolatnoma va combined documents

**Fayllar:** `FE/lib/screens/dalolatnoma_screen.dart`, `FE/lib/screens/combined_documents_screen.dart`.

Hozir:
- `_load()` har material uchun `getMaterialIncomes(materialId: ...)` chaqiradi va `incomes.first`ni tanlaydi (`dalolatnoma_screen.dart:64-69`; `combined_documents_screen.dart:73-77`).
- `getMaterialIncomes` `income_date DESC` qaytaradi (`BE/lib/server.dart:1181`), ya’ni default **eng yangi** kirim — FIFO’ga teskari.
- PDF/Excel’da bitta “Декларация №” ustuni bor (`dalolatnoma_screen.dart:356-365`, `513-536`; `combined_documents_screen.dart:527-547`).

Yangi:
1. `dalolatnoma-data` javobidagi `declarations` ishlatiladi; qo‘lda tanlash olib tashlanadi yoki faqat legacy holat uchun qoldiriladi.
2. Bitta material bir nechta deklaratsiyadan olingan bo‘lsa, ikki ko‘rinish (bu 2A dagi ruxsatnoma modeli; eski Variant A/B emas):
   - **Ko‘rinish 1 (tavsiya):** bitta material qatori, “Декларация №” katagida `DEK-001 (6.000 kg); DEK-002 (4.000 kg)`, izohda `RC20260002161 / RC20260002162`; “Нетто” — jami 10 kg; “Жами, дона” — bir marta.
   - **Ko‘rinish 2:** har deklaratsiya uchun alohida qator; “Жами, дона” faqat birinchi qatorda yoki proporsional bo‘linadi.
   Rasmiy hujjat talabi bo‘yicha Albert tasdiqlashi kerak (Q3). **TAXMIN**: bojxona formasi ko‘p deklaratsiyani bitta qatorda va ruxsatnoma raqamini qabul qiladimi, noma’lum.
3. `selectedIncomes` map o‘rniga `declarationsByMaterial: Map<int, List<...>>` ishlatiladi; har elementda `doc_number`, `permit_number`, `income_date`, `quantity_kg` bo‘ladi; PDF/Excel builder’lar shunga moslanadi.
4. Agar buyurtma allocation’siz (legacy) bo‘lsa, eski qo‘lda tanlash saqlanadi va sariq ogohlantirish chiqadi.

### 5.5 Kamomad dialogi

**Fayl:** `FE/lib/widgets/expense_report_view.dart` (yoki yangi `shortage_dialog.dart`).

`ApiException.code == 'INSUFFICIENT_MATERIAL'` bo‘lsa:

```
Rasxod yozilmadi — xom ashyo yetarli emas

Xom ashyo        Mahsulot       Ruxsatnoma       Talab      Mavjud     Kamomad
Limon efir moyi  2000000001     RC20260002161    12.345 kg  10.000 kg  2.345 kg
...

Eng eski mos kirimlar:
  DEK-2025-001 / RC20260002161 — 2025-01-10 — 10.000 kg qoldiq

[Yopish]  [Siryolarga o'tish]  [Ruxsatnomalar]
```

Muhim matn: “Buyurtma saqlandi, lekin rasxod yozilmadi. Eski rasxodlar o‘zgartirilmadi.” Bu foydalanuvchiga rollback bo‘lganini aniq aytadi.

Sabab bo‘yicha qo‘shimcha matn va tugma:

| `reason` | Matn | Tugma |
|---|---|---|
| `INCOME_DATE_NULL` | “Sanasi yo‘q kirimlar FIFO’da ishtirok etmaydi” | Siryolar’dagi warning |
| `PERMIT_NOT_ASSIGNED` | “Kirim ruxsatnomaga biriktirilmagan” | `PermitMappingScreen` |
| `PERMIT_NOT_MAPPED_TO_PRODUCT` | “Ruxsatnoma bu mahsulotga biriktirilmagan” | `PermitDetailScreen` |
| `PERMIT_EXPIRED` | “Ruxsatnoma buyurtma sanasida amal qilmaydi (muddati o‘tgan yoki ko‘rsatilmagan)” | `PermitDetailScreen` |
| `INCOME_AFTER_ORDER_DATE` | “Kirim buyurtma sanasidan keyin kelgan; FIFO cutoffga kirmaydi” | Siryolarga o‘tish |
| `NO_INCOME` | “Bu material bo‘yicha umuman kirim yo‘q” | Siryolarga o‘tish |
| `INSUFFICIENT_BALANCE` | “Mos kirimlar bor, lekin qoldiq yetmaydi” | Siryolarga o‘tish |

`order_screen.dart:247-262` ham shu dialogdan foydalanishi kerak: Excel yuklangach hisoblash 409 qaytarsa, foydalanuvchi kamomadni darhol ko‘radi.

### 5.6 Navigatsiya

Yangi alohida asosiy tab kerak emas: Siryolar allaqachon `main.dart:82-88`, `155-175` da bor. Siryolar ichida **Kirimlar | Katalog | Ruxsatnomalar** sub-tablari bo‘ladi:

- `CustomsPermitsScreen` — ro‘yxat va qo‘shish/tahrirlash;
- `PermitDetailScreen` — limit/sarflangan/qoldiq, qatorlar, mahsulotlar, bog‘langan kirimlar;
- `PermitMappingScreen` — 51 legacy kirimni biriktirish (banner va 2A.6);
- `IncomeUsageScreen` — push qilinadigan deklaratsiya tafsiloti.

---

## 6. Eski 59 buyurtma / 18 520 qatorni backfill qilish

### 6.1 Hajm va taxminlar

- 59 buyurtma, 18 520 `material_expenses` qatori — foydalanuvchi bergan raqam, **TAXMIN**.
- 51 `material_incomes` yozuvi — avvalgi API tekshiruvi; 016 dan keyin hammasida `permit_id` null. Backfilldan oldin 2A.6 mapping 51/51 tugagan bo‘lishi shart.
- Har bir yangi qator uchun kamida bitta allocation bo‘lishi kerak; legacy qatorlar bundan mustasno. Ba’zi qatorlar bir nechta kirimga bo‘linadi, shuning uchun allocation qatorlari 18 520 dan ko‘p bo‘lishi mumkin. **TAXMIN** — aniq son dry-run’da.
- Eski qatorlarda `expense_date` bo‘lmasligi mumkin; buyurtma sanasi ishlatiladi.
- Eski qatorlarning `quantity_kg` jonli turi `NUMERIC(14,6)` bo?lsa; agar 015 migratsiyasidan oldin u `DECIMAL(12,3)` bo?lsa, 015 faqat `DECIMAL(15,6)`ga ALTER qiladi.
- Backfill faqat 2A.9 dagi 16 (51/51 mapping) va 17 (permit-aware allocator) qadamlaridan keyin ishlaydi; permit jadvallarisiz yoki `permit_id` null kirimlar bilan boshlanmaydi.

### 6.2 Tamoyillar

1. **Eski rasxod qayta hisoblanmaydi.** Mavjud `quantity_kg` haqiqat sifatida olinadi; faqat unga kirim lotlari taqsimlanadi. Retsept o‘zgargan bo‘lsa ham tarix buzilmaydi.
2. **FIFO global:** buyurtmalar `order_date ASC, created_at ASC, id ASC` tartibida; har buyurtma ichida materiallar va mahsulotlar deterministik tartibda. Faqat `permit_id` biriktirilgan, `income_date` `permit_date..valid_until` oralig‘ida va `income_date <= order_date` bo‘lgan, `permit_products`da mahsulot mosligi bor lotlar ishtirok etadi — yangi allocator bilan bir xil qoidalar.
3. **Legacy siyosati (Q4 tasdiqlangan):** eski `material_expenses` o‘zgartirilmaydi. Har bir qator alohida taqsimlanadi; to‘liq taqsimlanmasa, o‘sha qator “legacy” ro‘yxatiga chiqariladi va unga partial allocation yozilmaydi. Butun backfill rollback qilinmaydi.
4. **Hech qanday “soxta” allocation yo‘q:** kirim yetmasa, mavjud bo‘lmagan deklaratsiyaga bog‘lanmaydi.
5. **Bir marta:** backfill idempotent emas (u mavjud allocation’larni qayta yozmaydi). Ikkinchi marta ishlatishdan oldin **branch’da** qayta boshlash kerak; prodda `DELETE FROM material_expense_allocations` ni ishlatish taqiqlanadi, chunki u yangi rasxod allocation’larini ham o‘chiradi. Skript mavjud allocation’larni ko‘rsa to‘xtaydi.
6. **Sana yo‘q:** `order_date` null bo‘lsa `created_at`; ikkalasi null bo‘lsa buyurtma `ORDER_DATE_MISSING` bilan legacy/skip ro‘yxatiga tushadi; FIFO cutoff taxmin qilinmaydi.
7. **Permit mosligi:** `permit_id` null, `valid_until` null, `income_date` `permit_date`–`valid_until` oralig‘idan tashqarida, `permit_products`da mahsulot yo‘q yoki `income_date > order_date` bo‘lgan lot backfill’da ham ishlatilmaydi. Sabab `legacy_unallocated`da `PERMIT_NOT_ASSIGNED` / `PERMIT_EXPIRED` / `PERMIT_NOT_MAPPED_TO_PRODUCT` / `INCOME_AFTER_ORDER_DATE` sifatida yoziladi. Bu yangi allocator bilan bir xil siyosat.
8. **Permit-material qoldig‘i backfill’da ham nazorat qilinadi:** limit tugagan qatordan allocation yozilmaydi; boshqa mos permit qoldig‘i bo‘lmasa qator `PERMIT_EXHAUSTED` sababli `legacy_unallocated`ga tushadi.
9. **Tartib qat’iy:** 015 → 016 → permit CRUD → 51/51 mapping → permit-aware allocator → backfill. Mapping tugamaguncha backfill dry-run ham ishga tushirilmaydi, chunki `permit_id` null lotlar hammasini legacy qilib qo‘yadi.

### 6.3 Dry-run

**Fayl (taklif):** `BE/tool/backfill_expense_allocations.dart`

**Old shart:** 016 qo‘llangan, 51/51 kirim ruxsatnomaga biriktirilgan va permit-aware allocator yoqilgan. Skript boshida `SELECT COUNT(*) FROM material_incomes WHERE permit_id IS NULL` bajaradi; natija 0 bo‘lmasa `PERMIT_MAPPING_INCOMPLETE` bilan to‘xtaydi (dry-run ham, apply ham).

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
  "permit_mapping": {
    "incomes_total": 51,
    "mapped": 51,
    "unmapped": 0
  },
  "permit_limit_warnings": [
    {
      "permit_id": 7,
      "permit_number": "RC20260002161",
      "raw_material_id": 13,
      "limit_kg": 630.0,
      "income_kg": 631.0,
      "over_kg": 1.0
    }
  ],
  "warnings": [
    {"type": "NULL_INCOME_DATE", "income_id": 7},
    {"type": "DUPLICATE_BARCODE", "order_id": 12, "barcode": "2000000001"},
    {"type": "PERMIT_EXPIRED", "income_id": 8, "order_id": 12},
    {"type": "PERMIT_NOT_MAPPED_TO_PRODUCT", "income_id": 9, "order_id": 12, "barcode": "2000000002"}
  ]
}
```

Dry-run **read-only** tranzaksiyada (`REPEATABLE READ READ ONLY`) ishlaydi, shunda 18 520 qator bo‘ylab hisoblash paytida ma’lumot siljib ketmaydi.

### 6.4 Neon BRANCH jarayoni

Neon’da branch — copy-on-write nusxa; prodga tegmasdan migratsiya va backfill’ni sinash uchun ideal.

1. **Branch yaratish:** Neon konsol/API orqali `backfill-2026-12-11` branch’ini `main`dan yaratish. (Bu vazifada bajarilmaydi.)
2. **Ulanish:** branch’ning `DATABASE_URL`ini environment’ga qo‘yish. Prod URL hech qachon ishlatilmaydi.
3. **Migratsiya:** `015_material_expense_allocations.sql` va `016_customs_permits.sql`ni branch’da qo‘llash (`PROJECT.md:116-120` usulida yoki `psql` bilan).
4. **Permitlarni kiritish va mapping:** real ruxsatnomalarni CRUD orqali kiritish; 51 legacy kirimni `PermitMappingScreen`/API bilan biriktirish. Tekshiruv: `SELECT COUNT(*) FROM material_incomes WHERE permit_id IS NULL` = 0. Bu qadam tugamaguncha keyingi qadam taqiqlanadi.
5. **Dry-run:** yuqoridagi skript; natijani JSON/CSV qilib Albert’ga ko‘rsatish.
6. **Kamomadlarni ko‘rib chiqish:** branch’da `legacy_unallocated` ro‘yxatini ko‘rish; iloji bo‘lsa kirim qo‘shish yoki permit mappingni tuzatish. Legacy qatorlar backfill’ni to‘xtatmaydi.
7. **Apply:** branch’da `--apply --confirm=YES`; verification SQL (6.6)ni ishga tushirish.
8. **Prod:** prod oldidan Neon snapshot yoki yana bir branch; keyin migratsiya + mapping + permit-aware allocator + backfill. Maintenance oynasi.
9. **Post-verify:** 6.6 query’lari prodda; UI’da legacy banner va `legacy_unallocated` ro‘yxati. `meta.unallocated_expense_rows` 0 bo‘lishi shart emas — qolganlar legacy.

### 6.5 Backfill algoritmi

```text
BEGIN
  pg_advisory_xact_lock(hashtext('material_expense_allocations_backfill'))

  unmapped = SELECT COUNT(*) FROM material_incomes WHERE permit_id IS NULL
  if unmapped > 0:
    THROW PermitMappingIncomplete(unmapped)   -- dry-run ham, apply ham to'xtaydi

  orders = SELECT id, order_date, created_at
           FROM orders
           WHERE EXISTS (SELECT 1 FROM material_expenses e WHERE e.order_id=orders.id)
           ORDER BY COALESCE(order_date, created_at), id

  materialIds = SELECT DISTINCT raw_material_id FROM material_expenses
  -- barcha kerakli lotlarni bitta so'rovda, global id ASC bo'yicha qulflash
  lock all = SELECT i.id FROM material_incomes i
             WHERE i.raw_material_id = ANY(materialIds)
               AND i.permit_id IS NOT NULL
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

    for expense in expenses:
      -- har expense qatori o'z (material, mahsulot) juftligi uchun 3.2 dagi
      -- permit-aware so'rovni oladi; oldingi yozilgan allocation'lar SUMga kiradi
      lots = SELECT ... (3.2, orderDate, expense.product_barcode)
      requiredMg = (expense.quantity_kg * 1000000)::bigint
      plan = allocateFifo(lots, requiredMg)
      if !plan.isComplete:
        legacy.add({expense, reason: diagnose(lots, orderDate), shortage})
        continue                             -- lotlar keyingi qatorlar uchun qoladi
      write plan.chunks

  permit_limit_warnings = checkPermitLimits(all permits)  -- bloklamaydi
  -- verification queries ichida
  COMMIT
```

**Muhim farq:** backfill mavjud `material_expenses` qatorlarini qayta hisoblamaydi; har qatorni o‘z `(raw_material_id, product_barcode)` juftligi bo‘yicha, buyurtma sanasidagi permit eligibility bilan taqsimlaydi. Yangi allocator esa ehtiyojni juftliklar bo‘yicha oldindan jamlaydi. Shu sababli backfill natijasi “tarixiy qatorlarni saqlash” maqsadiga mos, lekin yangi hisoblashning aynan nusxasi emas. Bu **TAXMIN** emas — Q4 legacy siyosatining natijasi.

Eslatma: backfill’da `material_expenses` qatorlari o‘chirilmaydi/yangilanmaydi; faqat allocation’lar qo‘shiladi. To‘liq taqsimlanmagan qatorlar allocation’siz qoladi va `legacy_unallocated` ro‘yxatiga chiqariladi; ularga partial allocation yozilmaydi.

Legacy rejimda kamomad butun tranzaksiyani rollback qilmaydi: qator ro‘yxatga yoziladi, lotlar keyingi qatorlar uchun qoladi. Skript `--out` JSON’da `legacy_unallocated`, sabablar va `permit_limit_warnings`ni beradi. Backfill paytida API yozuvlari to‘xtatilishi yoki maintenance rejimida bo‘lishi kerak; aks holda yangi rasxodlar bilan FIFO raqobatlashadi. Backfill’dan oldin 51/51 mapping tugagan bo‘lishi shart (6.3 old sharti).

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

-- 7) Permit eligibility buzilmaganmi? (bo'sh bo'lishi shart)
SELECT a.id, e.order_id, COALESCE(o.order_date, o.created_at)::date AS order_date,
       i.id AS income_id, i.permit_id, p.valid_until, e.product_barcode
FROM material_expense_allocations a
JOIN material_expenses e ON e.id = a.expense_id
JOIN orders o ON o.id = e.order_id
JOIN material_incomes i ON i.id = a.material_income_id
LEFT JOIN customs_permits p ON p.id = i.permit_id
WHERE i.permit_id IS NULL
   OR p.valid_until IS NULL
   OR COALESCE(o.order_date, o.created_at)::date > p.valid_until
   OR NOT EXISTS (
     SELECT 1
     FROM permit_products pp
     WHERE pp.permit_id = p.id
       AND pp.product_barcode = e.product_barcode
   );

-- 8) Permit-material exhaustion alertlari (ochiq alertlar biznes ko'rib chiqadi)
SELECT id, permit_id, permit_material_id, raw_material_id, exhausted_at, acknowledged_at
FROM permit_material_alerts
ORDER BY acknowledged_at NULLS FIRST, exhausted_at DESC, permit_id, raw_material_id;
```

1–4 va 7-query’lar **bo‘sh** qaytishi shart. 5-query — legacy ro‘yxati; bo‘sh bo‘lishi shart emas. 6-queryda `allocated_kg <= expense_kg`; `legacy_kg` — farq. 8-query — exhaustion alertlari; ochiqlari tasdiqlanmaguncha ko‘rsatiladi.

### 6.7 Rollback va legacy siyosati

- **Backfill rollback:** faqat branch’dagi sinov nusxasida `DELETE FROM material_expense_allocations;` yoki branch’ni o‘chirish. Prodda bu jadvalni to‘liq tozalash taqiqlanadi.
- **015 rollback:** `DROP TABLE material_expense_allocations;`. `quantity_kg`ni `DECIMAL(12,3)`ga qaytarish tavsiya etilmaydi — mg aniqligi yo‘qoladi; kengaytirilgan ustun qolishi mumkin.
- **016 rollback:** tartib bilan `ALTER TABLE material_incomes DROP COLUMN permit_id;` → `DROP TABLE permit_products;` → `DROP TABLE permit_materials;` → `DROP TABLE customs_permits;`. Bu ruxsatnoma ma’lumotlarini butunlay o‘chiradi; prodda faqat snapshot/branch bilan qaytariladi. Backfill allocation’lari `material_incomes`ga bog‘langanligi uchun 016 rollback faqat 015 bilan birga yoki allocation’lar tozalangandan keyin mantiqiy.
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
| 51 legacy kirim mapping tugamaydi | Yuqori | Yangi allocator yoqilmaydi | `PermitMappingScreen` progress; 51/51 gate (2A.6) |
| `permit_products` bo‘sh yoki mahsulot mos emas | O‘rta | Lot hech qaysi mahsulotga ishlamaydi | UI warning; `PERMIT_NOT_MAPPED_TO_PRODUCT`; verification 7 |
| Ruxsatnoma muddati noto‘g‘ri | O‘rta | Lot ishlatilmaydi yoki muddati o‘tgan lot ishlatiladi | `valid_until` validatsiyasi; verification 7 |
| Permit-material qoldig‘i tugashi | O‘rta | Shu ruxsatnoma qatori bo‘yicha yangi sarf taqiqlanadi | Ochiq alert; boshqa mos permit FIFO’si yoki `PERMIT_EXHAUSTED` |
| Bir xil TNVED bir nechta qatorda | Yuqori | Noto‘g‘ri qator tanlash | Taklif + foydalanuvchi tasdig‘i; silent auto yo‘q (2A.5) |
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

**Ruxsatnoma modeli bo‘yicha majburiy tartib (yakuniy qaror):** 1–13 — bazaviy ishlar; ular ustiga 2A.9 dagi 14–18 qadamlar majburiy. Amaliy ketma-ketlik: 1 (015) → 14 (016) → 15 (permit CRUD) → 16 (51/51 mapping + deklaratsiya qatorini moslash) → 17 (permit-aware allocator; 3-qadam shu yerda) → 18 (testlar + backfill; 12-qadam shu yerda). 16 tugamaguncha 17 yoqilmaydi; 17 tugamaguncha 18 boshlanmaydi. 2, 4–11 va 13 qadamlar 15–17 bilan parallel tayyorlanishi mumkin, lekin allocator switch gate’i buzilmaydi.

Har bir qadamdan keyin: `dart analyze` (backend/frontend), unit testlar, branch’da API smoke test. Commit faqat alohida vazifada.

### 7.2 Qabul mezonlari

1. Yangi buyurtma uchun har bir `material_expenses` qatori kamida bitta `material_expense_allocations` qatoriga ega (legacy qatorlar bundan mustasno).
2. Har bir expense bo‘yicha allocation’lar `quantity_mg` yig‘indisi `quantity_kg * 1e6`ga teng.
3. Har bir kirim bo‘yicha allocation yig‘indisi `netto_kg * 1e6`dan oshmaydi.
4. FIFO: allocation’lar `income_date ASC, created_at ASC, id ASC`; `income_date <= order_date`. `order_date` null bo‘lsa `created_at`; ikkalasi null bo‘lsa 400 `ORDER_DATE_MISSING`.
5. Kamomadda 409, `shortages` to‘liq ro‘yxat, DB’da hech qanday yangi yozuv yo‘q; eski holat saqlanadi.
6. `expense-report` va `dalolatnoma-data` deklaratsiya raqamlarini beradi.
7. Siryolar > Kirimlar qoldiqni ko‘rsatadi; 0 qoldiq filtri ishlaydi; `income_date` null kirimlar uchun “Sanasi yo‘q kirimlar: N” banneri ko‘rinadi.
8. Backfill dry-run 59/18 520ni qamrab oladi (**TAXMIN** — 1.4; aniq sonlar dry-run’da chiqadi); apply’dan keyin 1–4 verification query’lari bo‘sh, legacy ro‘yxati alohida ko‘rinadi.
9. Runtime `CREATE TABLE` yo‘q; migratsiya — yagona sxema manbasi.
10. `income_date` null lotlar FIFO’ga kirmaydi va hech qanday allocation olmaydi.
11. Har bir yangi allocation qiluvchi kirim `permit_id`ga ega; ruxsatnoma `permit_products` orqali buyurtma mahsulotiga biriktirilgan; `material_income_products` ishlatilmaydi.
12. 51 legacy kirimning barchasi `permit_id`ga ega (`permit_id IS NULL` = 0); shundan keyingina 17-qadam (allocator) yoqiladi. 016 dan keyin yangi kirim `permit_id`siz saqlanmaydi (`PERMIT_REQUIRED`).
13. Permit-material qoldig‘i 0 dan pastga tushmaydi; qoldiq tugaganda alert ochiladi va yangi rasxod boshqa mos permitga o‘tadi yoki `PERMIT_EXHAUSTED` qaytaradi (2A.4).
14. Deklaratsiya qatori ruxsatnoma qatoriga avtomatik taklif + foydalanuvchi tasdig‘i bilan moslanadi; TNVED noyob emas.
15. `PUT /api/material-incomes/<id>/permit`: bir xil permit/material uchun boshqa kirimlar yig‘indisi + tekshirilayotgan kirim `<= SUM(permit_materials.net_kg)`; tenglik ruxsat, oshish yoki `income_date` davridan chiqish 409 va yozuvsiz.
16. Mahsulot `qty_pcs`/`net_kg`/`value_usd` limitlari 017 orqali saqlanadi va rasxod bosqichida tekshiriladi; oshish `PERMIT_PRODUCT_LIMIT_EXCEEDED`, blok yoki ogohlantirish bo‘yicha qaror ochiq.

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
| Q13 | `income_date` nimani anglatadi? | **Tavsiya:** haqiqiy ombor qabul sanasi; FIFO cutoff va `valid_until` shu sanaga tayanadi. Muqobil: deklaratsiya/bojxona rasmiylashtirish sanasi. Hozircha test fixture’da deklaratsiya sanasi | **Ochiq** — tasdiqlanmagan; **TAXMIN** |
| Q14 | `customs_permits.valid_until` null bo‘lsa? | Ruxsatnoma lotlari allocatorga kirmaydi; `PERMIT_EXPIRED` (“amal qilish muddati yo‘q”) sifatida ko‘rsatiladi; UI `PermitDetailScreen`ga yo‘naltiradi | **Tasdiqlangan** (2A.3/3.9/4.1A) |
| Q15 | Mahsulot limiti oshganda `PERMIT_PRODUCT_LIMIT_EXCEEDED` bilan buyurtmani bloklash kerakmi yoki faqat ogohlantirishmi? | Ochiq; biznes qarori kerak | **Ochiq** |

**A/B qarori (yakuniy):** Variant B tanlandi, ammo `material_income_products` modeli bilan emas — **ruxsatnoma modeli** (`customs_permits`, `permit_materials`, `permit_products`, `material_incomes.permit_id`) bilan. Qaror 2026-12-11 da qabul qilingan; 2A.1–2A.10 shu modelga mos. 2A.6 dagi 51/51 mapping va 2A.9 dagi 14–18 qadamlar majburiy.

### 7.4 Qamrovdan tashqari (keyingi bosqichlar)

- `fh` ombor moduli bilan integratsiya (bu dizayn faqat legacy siryo jadvallari).
- Xarid narxi, partiya tannarxi, FIFO qiymat hisobi (hozir faqat miqdor).
- Ko‘p zavod/factory scoping.
- Rasxodni bekor qilish (reversal) va audit jurnali.
- Avtomatik kirim qo‘shish (import) va deklaratsiya fayllarini OCR qilish.
- Foydalanuvchi huquqlari (auth permissions) va rollari.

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
- `BE/migrations/016_customs_permits.sql` — ruxsatnoma modeli jadvallari va `material_incomes.permit_id`
- `FE/lib/screens/customs_permits_screen.dart` — ruxsatnomalar ro‘yxati va qo‘shish/tahrirlash
- `FE/lib/screens/permit_detail_screen.dart` — limit/sarflangan/qoldiq, qatorlar, mahsulotlar
- `FE/lib/screens/permit_mapping_screen.dart` — 51 legacy kirimni biriktirish
- `BE/test/fifo_allocator_test.dart` — FIFO unit testlari
- `BE/tool/test_material_allocations_api.dart` — API allocation testlari

---

## Ilova B. Hujjatda ishlatilgan belgilar

- **TAXMIN** — tekshirilmagan taxmin; branch yoki jonli sxema bilan tasdiqlanishi shart.
- **R1–R13** — biznes qoidalari (2.1).
- **T1–T22** — test senariylari (3.8).
- **P1–P10** — joriy kamchiliklar (1.2).
- **PT1–PT14** — ruxsatnoma modeli testlari (2A.8); 1.2 dagi P1–P10 bilan aralashtirmaslik kerak.
- **Q1–Q14** — qarorlar va ochiq savollar (7.3); bir qismi tasdiqlangan, Q2/Q3 Albert qarori, Q13 ochiq.
- **2A** — yakuniy ruxsatnoma modeli qarori (`customs_permits`, `permit_materials`, `permit_products`, `material_incomes.permit_id`); `material_income_products` ishlatilmaydi.

---

**Yakuniy eslatma:** bu hujjat faqat dizayn. Keyingi qadam — 7.1 dagi 1-qadam (015) va 2A.9 dagi 14–15 qadamlarni alohida branch’da bajarish, `016`ni Neon branch’da sinash, 16-qadam (51/51 mapping)ni yakunlash va shundan keyingina 17 (permit-aware allocator) va 18 (backfill)ga o‘tish. Q13 (`income_date` ma’nosi), Q2/Q3 (dalolatnoma formati) biznes tomonidan tasdiqlanishi kerak.
