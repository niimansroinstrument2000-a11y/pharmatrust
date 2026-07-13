-- =============================================================
-- Pharmacy Trusted Agent — InsForge Database Schema
-- Run this SQL in the InsForge SQL editor (Dashboard > SQL)
-- =============================================================

-- 1. Medications Catalog
CREATE TABLE IF NOT EXISTS medications (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name        TEXT NOT NULL,
  generic_name TEXT,
  category    TEXT,
  description TEXT,
  dosage      TEXT,
  manufacturer TEXT,
  price_ghs   NUMERIC(10,2),
  requires_prescription BOOLEAN DEFAULT false,
  image_url   TEXT,
  created_at  TIMESTAMPTZ DEFAULT now()
);

-- 2. Pharmacies Directory
CREATE TABLE IF NOT EXISTS pharmacies (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name          TEXT NOT NULL,
  address       TEXT,
  city          TEXT,
  region        TEXT,
  phone         TEXT,
  email         TEXT,
  license_number TEXT UNIQUE,
  is_verified   BOOLEAN DEFAULT false,
  image_url     TEXT,
  latitude      NUMERIC(9,6),
  longitude     NUMERIC(9,6),
  created_at    TIMESTAMPTZ DEFAULT now()
);

-- 3. Pharmacy Inventory (prices per pharmacy)
CREATE TABLE IF NOT EXISTS pharmacy_medications (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  pharmacy_id     UUID REFERENCES pharmacies(id) ON DELETE CASCADE,
  medication_id   UUID REFERENCES medications(id) ON DELETE CASCADE,
  price_ghs       NUMERIC(10,2),
  in_stock        BOOLEAN DEFAULT true,
  updated_at      TIMESTAMPTZ DEFAULT now()
);

-- 4. Pharmacy Reviews
CREATE TABLE IF NOT EXISTS reviews (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  pharmacy_id UUID REFERENCES pharmacies(id) ON DELETE CASCADE,
  rating      INTEGER CHECK (rating >= 1 AND rating <= 5),
  comment     TEXT,
  created_at  TIMESTAMPTZ DEFAULT now()
);

-- 5. Medication Reviews
CREATE TABLE IF NOT EXISTS medication_reviews (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id       UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  medication_id UUID REFERENCES medications(id) ON DELETE CASCADE,
  rating        INTEGER CHECK (rating >= 1 AND rating <= 5),
  comment       TEXT,
  created_at    TIMESTAMPTZ DEFAULT now()
);

-- 6. Authenticity Check Records
CREATE TABLE IF NOT EXISTS authenticity_checks (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id         UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  medication_name TEXT,
  batch_number    TEXT,
  manufacturer    TEXT,
  nafdac_number   TEXT,
  result          TEXT CHECK (result IN ('genuine', 'suspicious', 'not_found')),
  checked_at      TIMESTAMPTZ DEFAULT now()
);

-- 7. User Favorites
CREATE TABLE IF NOT EXISTS user_favorites (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  item_type  TEXT CHECK (item_type IN ('pharmacy', 'medication')),
  item_id    UUID,
  created_at TIMESTAMPTZ DEFAULT now(),
  UNIQUE(user_id, item_type, item_id)
);

-- =============================================================
-- Row Level Security (RLS) Policies
-- =============================================================

-- Enable RLS on all tables
ALTER TABLE medications ENABLE ROW LEVEL SECURITY;
ALTER TABLE pharmacies ENABLE ROW LEVEL SECURITY;
ALTER TABLE pharmacy_medications ENABLE ROW LEVEL SECURITY;
ALTER TABLE reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE medication_reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE authenticity_checks ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_favorites ENABLE ROW LEVEL SECURITY;

-- Medications: public read
CREATE POLICY "medications_public_read" ON medications
  FOR SELECT USING (true);

-- Pharmacies: public read
CREATE POLICY "pharmacies_public_read" ON pharmacies
  FOR SELECT USING (true);

-- Pharmacy medications: public read
CREATE POLICY "pharm_meds_public_read" ON pharmacy_medications
  FOR SELECT USING (true);

-- Reviews: authenticated users can insert/update own
CREATE POLICY "reviews_insert_own" ON reviews
  FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "reviews_select_own" ON reviews
  FOR SELECT USING (auth.uid() = user_id OR user_id IS NULL);
CREATE POLICY "reviews_update_own" ON reviews
  FOR UPDATE USING (auth.uid() = user_id);

-- Medication reviews: same pattern
CREATE POLICY "med_reviews_insert_own" ON medication_reviews
  FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "med_reviews_select_own" ON medication_reviews
  FOR SELECT USING (auth.uid() = user_id OR user_id IS NULL);
CREATE POLICY "med_reviews_update_own" ON medication_reviews
  FOR UPDATE USING (auth.uid() = user_id);

-- Authenticity checks: auth users insert, read own
CREATE POLICY "checks_insert_auth" ON authenticity_checks
  FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "checks_select_own" ON authenticity_checks
  FOR SELECT USING (auth.uid() = user_id);

-- Favorites: private per user
CREATE POLICY "favs_insert_own" ON user_favorites
  FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "favs_select_own" ON user_favorites
  FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "favs_delete_own" ON user_favorites
  FOR DELETE USING (auth.uid() = user_id);

-- =============================================================
-- Indexes for performance
-- =============================================================
CREATE INDEX IF NOT EXISTS idx_medications_name ON medications(name);
CREATE INDEX IF NOT EXISTS idx_medications_category ON medications(category);
CREATE INDEX IF NOT EXISTS idx_pharmacies_region ON pharmacies(region);
CREATE INDEX IF NOT EXISTS idx_pharmacies_verified ON pharmacies(is_verified);
CREATE INDEX IF NOT EXISTS idx_pharm_meds_pharmacy ON pharmacy_medications(pharmacy_id);
CREATE INDEX IF NOT EXISTS idx_pharm_meds_medication ON pharmacy_medications(medication_id);
CREATE INDEX IF NOT EXISTS idx_reviews_pharmacy ON reviews(pharmacy_id);
CREATE INDEX IF NOT EXISTS idx_med_reviews_medication ON medication_reviews(medication_id);
CREATE INDEX IF NOT EXISTS idx_checks_user ON authenticity_checks(user_id);
CREATE INDEX IF NOT EXISTS idx_favs_user ON user_favorites(user_id);

-- =============================================================
-- Seed Data — Ghanaian Medications & Pharmacies
-- =============================================================

-- Medications
INSERT INTO medications (name, generic_name, category, description, dosage, manufacturer, price_ghs, requires_prescription, image_url) VALUES
  ('Lonart', 'Artemether / Lumefantrine', 'Antimalarial', 'First-line treatment for uncomplicated malaria. Widely used across Ghana.', 'Tablet 80/480mg', 'Danadana Pharmaceuticals', 35.00, true, 'https://images.unsplash.com/photo-1550572017-edd951b55104?w=400&q=80'),
  ('Coartem', 'Artemether / Lumefantrine', 'Antimalarial', 'Fixed-dose combination antimalarial medication manufactured by Novartis.', 'Tablet 20/120mg', 'Novartis', 45.00, true, 'https://images.unsplash.com/photo-1550572017-edd951b55104?w=400&q=80'),
  ('Amoxicillin 500mg', 'Amoxicillin', 'Antibiotic', 'Broad-spectrum antibiotic for bacterial infections including respiratory and urinary tract infections.', 'Capsule 500mg', 'Kinapharma Limited', 15.00, true, 'https://images.unsplash.com/photo-1586576481940-6ffa2ab1ff08?w=400&q=80'),
  ('Paracetamol 500mg', 'Acetaminophen', 'Pain Relief', 'Common pain reliever and fever reducer. Available over the counter.', 'Tablet 500mg', 'Ernest Chemists', 5.00, false, 'https://images.unsplash.com/photo-1584308666744-24d5c474f2ae?w=400&q=80'),
  ('Metformin 500mg', 'Metformin Hydrochloride', 'Antidiabetic', 'First-line medication for type 2 diabetes management.', 'Tablet 500mg', 'Aventis Pharma', 12.00, true, 'https://images.unsplash.com/photo-1586015555751-63bb986adf62?w=400&q=80'),
  ('Ibuprofen 400mg', 'Ibuprofen', 'Pain Relief', 'Non-steroidal anti-inflammatory drug for pain and inflammation.', 'Tablet 400mg', 'Phyto-Riker', 8.00, false, 'https://images.unsplash.com/photo-1549576490-09b8e37eeb32?w=400&q=80'),
  ('Amlodipine 5mg', 'Amlodipine Besylate', 'Antihypertensive', 'Calcium channel blocker for high blood pressure and angina.', 'Tablet 5mg', 'AstraZeneca', 18.00, true, 'https://images.unsplash.com/photo-1586015555751-63bb986adf62?w=400&q=80'),
  ('Vitamin C 1000mg', 'Ascorbic Acid', 'Vitamin & Supplement', 'Immune system support and antioxidant. Popular in Ghana.', 'Tablet 1000mg', 'M&G Pharmaceuticals', 10.00, false, 'https://images.unsplash.com/photo-1584308666744-24d5c474f2ae?w=400&q=80'),
  ('Omeprazole 20mg', 'Omeprazole', 'Gastrointestinal', 'Proton pump inhibitor for acid reflux and gastric ulcers.', 'Capsule 20mg', 'Sandoz', 14.00, true, 'https://images.unsplash.com/photo-1586576481940-6ffa2ab1ff08?w=400&q=80'),
  ('Doxycycline 100mg', 'Doxycycline Hyclate', 'Antibiotic', 'Tetracycline antibiotic for bacterial infections and malaria prophylaxis.', 'Capsule 100mg', 'Pfizer', 20.00, true, 'https://images.unsplash.com/photo-1586576481940-6ffa2ab1ff08?w=400&q=80'),
  ('Multivitamin Tablets', 'Multivitamin', 'Vitamin & Supplement', 'Daily multivitamin with essential vitamins and minerals.', 'Tablet', 'Ghana Pharmaceutical Co.', 25.00, false, 'https://images.unsplash.com/photo-1584308666744-24d5c474f2ae?w=400&q=80'),
  ('Salbutamol Inhaler', 'Salbutamol Sulfate', 'Respiratory', 'Reliever inhaler for asthma and COPD symptoms.', 'Inhaler 100mcg', 'GlaxoSmithKline', 55.00, true, 'https://images.unsplash.com/photo-1586576481940-6ffa2ab1ff08?w=400&q=80')
ON CONFLICT DO NOTHING;

-- Pharmacies
INSERT INTO pharmacies (name, address, city, region, phone, email, license_number, is_verified, image_url, latitude, longitude) VALUES
  ('Ernest Chemists Ltd', 'Ring Road Central', 'Accra', 'Greater Accra', '+233 302 234 567', 'info@ernestchemists.com', 'PC/GH/2020/001', true, 'https://images.unsplash.com/photo-1585435557343-3b092031a831?w=400&q=80', 5.5600, -0.2000),
  ('Kinapharma Limited', 'Kwame Nkrumah Avenue', 'Accra', 'Greater Accra', '+233 302 678 901', 'info@kinapharma.com', 'PC/GH/2020/002', true, 'https://images.unsplash.com/photo-1571772996219-74ad1a108e06?w=400&q=80', 5.5540, -0.2000),
  ('Ashford Pharmacy', 'Oxford Street, Osu', 'Accra', 'Greater Accra', '+233 302 345 678', 'ashford@pharmacy.com', 'PC/GH/2021/015', true, 'https://images.unsplash.com/photo-1571772996219-74ad1a108e06?w=400&q=80', 5.5610, -0.1800),
  ('Danadana Pharmacy', 'Adabraka Market', 'Accra', 'Greater Accra', '+233 302 456 789', 'info@danadanapharma.com', 'PC/GH/2021/022', true, 'https://images.unsplash.com/photo-1585435557343-3b092031a831?w=400&q=80', 5.5580, -0.2080),
  ('Apex Pharmacy', 'Adum', 'Kumasi', 'Ashanti', '+233 322 234 567', 'apex@pharmacy.com', 'PC/GH/2020/045', true, 'https://images.unsplash.com/photo-1571772996219-74ad1a108e06?w=400&q=80', 6.6950, -1.6210),
  ('Ghana Pharmacy Company', 'Prempeh II Street', 'Kumasi', 'Ashanti', '+233 322 678 901', 'info@ghanapharmacy.com', 'PC/GH/2021/033', true, 'https://images.unsplash.com/photo-1585435557343-3b092031a831?w=400&q=80', 6.6880, -1.6250),
  ('M&G Pharmacy', 'Commercial Area', 'Tamale', 'Northern', '+233 372 234 567', 'mg@pharmacy.com', 'PC/GH/2022/001', false, 'https://images.unsplash.com/photo-1571772996219-74ad1a108e06?w=400&q=80', 9.4030, -0.8390),
  ('Royal Pharmacy', 'Takoradi Market Circle', 'Takoradi', 'Western', '+233 312 234 567', 'royal@pharmacy.com', 'PC/GH/2022/012', true, 'https://images.unsplash.com/photo-1585435557343-3b092031a831?w=400&q=80', 4.8920, -1.7550),
  ('Wellness Pharmacy', 'Ho Main Market', 'Ho', 'Volta', '+233 362 234 567', 'wellness@pharmacy.com', 'PC/GH/2023/008', false, 'https://images.unsplash.com/photo-1571772996219-74ad1a108e06?w=400&q=80', 6.6100, 0.4710),
  ('City Pharmacy', 'Sunyani Road', 'Sunyani', 'Bono', '+233 352 234 567', 'city@pharmacy.com', 'PC/GH/2023/021', true, 'https://images.unsplash.com/photo-1585435557343-3b092031a831?w=400&q=80', 7.3390, -2.3280)
ON CONFLICT DO NOTHING;

-- Pharmacy Inventory (linking medications to pharmacies with prices)
WITH meds AS (SELECT id, name FROM medications),
     pharms AS (SELECT id, name FROM pharmacies)
INSERT INTO pharmacy_medications (pharmacy_id, medication_id, price_ghs, in_stock)
SELECT p.id, m.id,
  CASE
    WHEN m.name = 'Lonart' THEN 35.00
    WHEN m.name = 'Coartem' THEN 45.00
    WHEN m.name = 'Amoxicillin 500mg' THEN 15.00
    WHEN m.name = 'Paracetamol 500mg' THEN 5.00
    WHEN m.name = 'Metformin 500mg' THEN 12.00
    WHEN m.name = 'Ibuprofen 400mg' THEN 8.00
    WHEN m.name = 'Amlodipine 5mg' THEN 18.00
    WHEN m.name = 'Vitamin C 1000mg' THEN 10.00
    WHEN m.name = 'Omeprazole 20mg' THEN 14.00
    WHEN m.name = 'Doxycycline 100mg' THEN 20.00
    WHEN m.name = 'Multivitamin Tablets' THEN 25.00
    WHEN m.name = 'Salbutamol Inhaler' THEN 55.00
    ELSE 10.00
  END,
  (random() > 0.2)
FROM meds m, pharms p
WHERE (p.name LIKE '%Ernest%' OR p.name LIKE '%Kina%' OR p.name LIKE '%Ashford%' OR p.name LIKE '%Danadana%' OR p.name LIKE '%Apex%')
  AND m.name IN ('Lonart', 'Coartem', 'Amoxicillin 500mg', 'Paracetamol 500mg', 'Metformin 500mg', 'Ibuprofen 400mg', 'Vitamin C 1000mg')
ON CONFLICT DO NOTHING;

-- Additional inventory for specific pharmacies
INSERT INTO pharmacy_medications (pharmacy_id, medication_id, price_ghs, in_stock)
SELECT p.id, m.id,
  CASE
    WHEN m.name = 'Amlodipine 5mg' THEN 18.00
    WHEN m.name = 'Omeprazole 20mg' THEN 14.00
    WHEN m.name = 'Salbutamol Inhaler' THEN 55.00
    ELSE 10.00
  END,
  true
FROM (SELECT id, name FROM medications WHERE name IN ('Amlodipine 5mg', 'Omeprazole 20mg', 'Salbutamol Inhaler')) m,
     (SELECT id, name FROM pharmacies WHERE name IN ('Ghana Pharmacy Company', 'Royal Pharmacy', 'City Pharmacy')) p
ON CONFLICT DO NOTHING;
