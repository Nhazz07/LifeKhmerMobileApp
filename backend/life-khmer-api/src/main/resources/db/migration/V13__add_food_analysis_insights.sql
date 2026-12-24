-- Store AI vitamin/mineral insights and eating recommendation for scanned foods
ALTER TABLE food_analyses
    ADD COLUMN vitamins_json TEXT NOT NULL DEFAULT '[]',
    ADD COLUMN recommendation VARCHAR(30) NOT NULL DEFAULT 'MODERATE',
    ADD COLUMN recommendation_reason TEXT;
