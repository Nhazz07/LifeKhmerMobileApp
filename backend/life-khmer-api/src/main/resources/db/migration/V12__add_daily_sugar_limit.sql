-- Daily sugar limit set by the user (e.g. a doctor-recommended target in grams)
ALTER TABLE users
    ADD COLUMN daily_sugar_limit_g NUMERIC(10, 2) NOT NULL DEFAULT 30.00;
