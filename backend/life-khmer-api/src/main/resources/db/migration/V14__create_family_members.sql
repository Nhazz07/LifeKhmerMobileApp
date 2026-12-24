CREATE TABLE family_members (
    id UUID PRIMARY KEY,
    owner_user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    full_name VARCHAR(100) NOT NULL,
    relationship VARCHAR(50) NOT NULL,
    date_of_birth DATE,
    gender VARCHAR(30),
    daily_sugar_limit_g NUMERIC(10, 2) NOT NULL DEFAULT 30.00,
    created_at TIMESTAMP NOT NULL,
    updated_at TIMESTAMP NOT NULL
);
CREATE INDEX idx_family_members_owner ON family_members(owner_user_id);

ALTER TABLE health_measurements
    ADD COLUMN family_member_id UUID REFERENCES family_members(id) ON DELETE CASCADE;
CREATE INDEX idx_health_measurements_family ON health_measurements(family_member_id, recorded_at DESC);
