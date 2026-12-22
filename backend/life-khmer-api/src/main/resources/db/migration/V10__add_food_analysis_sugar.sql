-- Store the AI-estimated sugar amount with each food analysis
ALTER TABLE food_analyses
    ADD COLUMN estimated_sugar NUMERIC(10, 2) NOT NULL DEFAULT 0;
