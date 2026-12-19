-- Add Khmer display names for seeded Cambodian foods
ALTER TABLE foods ADD COLUMN name_km VARCHAR(150);

UPDATE foods SET name_km = 'បាយសាច់ជ្រូក'
WHERE id = 'b1111111-1111-1111-1111-111111111101';

UPDATE foods SET name_km = 'អាម៉ុកត្រី'
WHERE id = 'b1111111-1111-1111-1111-111111111102';

UPDATE foods SET name_km = 'គុយទាវភ្នំពេញ'
WHERE id = 'b1111111-1111-1111-1111-111111111103';

UPDATE foods SET name_km = 'សម្លកកូរ'
WHERE id = 'b1111111-1111-1111-1111-111111111104';

UPDATE foods SET name_km = 'ឡុកឡាក់សាច់គោ'
WHERE id = 'b1111111-1111-1111-1111-111111111105';

UPDATE foods SET name_km = 'នំបញ្ចុក'
WHERE id = 'b1111111-1111-1111-1111-111111111106';

UPDATE foods SET name_km = 'ផ្លែស្វាយខ្មែរ'
WHERE id = 'b1111111-1111-1111-1111-111111111107';

UPDATE foods SET name_km = 'ញាំត្រយូងចេក'
WHERE id = 'b1111111-1111-1111-1111-111111111108';
