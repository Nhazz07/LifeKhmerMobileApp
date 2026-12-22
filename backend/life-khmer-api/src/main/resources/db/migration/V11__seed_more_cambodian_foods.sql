-- Seed additional authentic Cambodian foods (per 100g)
INSERT INTO foods (
    id, category_id, name, name_km, normalized_name, serving_unit,
    calories_per_100g, protein_per_100g, carbohydrates_per_100g, fat_per_100g, sugar_per_100g, fiber_per_100g,
    created_at, updated_at
)
VALUES
(
    'b1111111-1111-1111-1111-111111111109',
    'a1111111-1111-1111-1111-111111111103',
    'Cha Kroeung (Lemongrass Beef Stir-Fry)',
    'ឆាគ្រឿងសាច់គោ',
    'cha kroeung lemongrass beef stir fry',
    'g',
    175.00, 15.50, 6.50, 9.50, 2.20, 1.00,
    CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
),
(
    'b1111111-1111-1111-1111-111111111110',
    'a1111111-1111-1111-1111-111111111103',
    'Cha Traop Dot (Stir-Fried Eggplant with Pork)',
    'ឆាត្រប់សាច់ជ្រូក',
    'cha traop dot stir fried eggplant with pork',
    'g',
    128.00, 7.00, 7.00, 8.00, 3.00, 2.80,
    CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
),
(
    'b1111111-1111-1111-1111-111111111111',
    'a1111111-1111-1111-1111-111111111102',
    'Mee Cha (Fried Yellow Noodles)',
    'មីឆា',
    'mee cha fried yellow noodles',
    'g',
    160.00, 6.50, 22.00, 5.20, 2.60, 1.20,
    CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
),
(
    'b1111111-1111-1111-1111-111111111112',
    'a1111111-1111-1111-1111-111111111102',
    'Samlor Machu Kroeung (Sour Lemongrass Soup)',
    'សម្លម្ជូរគ្រឿង',
    'samlor machu kroeung sour lemongrass soup',
    'g',
    75.00, 5.50, 7.50, 2.50, 2.80, 1.80,
    CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
),
(
    'b1111111-1111-1111-1111-111111111113',
    'a1111111-1111-1111-1111-111111111101',
    'Prahok Ang (Grilled Prahok with Vegetables)',
    'ប្រហុកអាំង',
    'prahok ang grilled prahok with vegetables',
    'g',
    160.00, 12.50, 5.00, 10.00, 1.50, 1.60,
    CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
),
(
    'b1111111-1111-1111-1111-111111111114',
    'a1111111-1111-1111-1111-111111111101',
    'Banh Chiao (Khmer Savory Crepe)',
    'បាញ់ឆែវ',
    'banh chiao khmer savory crepe',
    'g',
    145.00, 6.50, 16.00, 6.00, 2.50, 1.40,
    CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
),
(
    'b1111111-1111-1111-1111-111111111115',
    'a1111111-1111-1111-1111-111111111101',
    'Green Mango Salad (Niam Svaay)',
    'ញាំស្វាយ',
    'green mango salad niam svaay',
    'g',
    78.00, 1.40, 15.50, 1.80, 9.50, 2.40,
    CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
),
(
    'b1111111-1111-1111-1111-111111111116',
    'a1111111-1111-1111-1111-111111111101',
    'Khmer Chicken Salad (Niam Sach Moan)',
    'ញាំសាច់មាន់',
    'khmer chicken salad niam sach moan',
    'g',
    132.00, 13.00, 7.00, 5.80, 3.50, 2.00,
    CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
),
(
    'b1111111-1111-1111-1111-111111111117',
    'a1111111-1111-1111-1111-111111111104',
    'Cha Houy Teuk (Grass Jelly Dessert)',
    'ឆាហយទឹក',
    'cha houy teuk grass jelly dessert',
    'g',
    112.00, 0.80, 25.00, 1.20, 19.00, 0.60,
    CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
),
(
    'b1111111-1111-1111-1111-111111111118',
    'a1111111-1111-1111-1111-111111111104',
    'Num Plae Ai (Sticky Rice Balls in Coconut Milk)',
    'នំផ្លែអាយ',
    'num plae ai sticky rice balls in coconut milk',
    'g',
    185.00, 2.40, 33.00, 5.00, 13.50, 1.20,
    CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
),
(
    'b1111111-1111-1111-1111-111111111119',
    'a1111111-1111-1111-1111-111111111104',
    'Chek Ktis (Banana in Coconut Milk)',
    'ចេកខ្ទិះ',
    'chek ktis banana in coconut milk',
    'g',
    138.00, 1.30, 24.00, 4.20, 15.00, 1.80,
    CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
),
(
    'b1111111-1111-1111-1111-111111111120',
    'a1111111-1111-1111-1111-111111111104',
    'Num Chek Chien (Banana Fritters)',
    'នំចេកចៀន',
    'num chek chien banana fritters',
    'g',
    230.00, 2.00, 38.00, 8.50, 16.00, 1.50,
    CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
),
(
    'b1111111-1111-1111-1111-111111111121',
    'a1111111-1111-1111-1111-111111111104',
    'Ak Ambok (Pounded Rice with Banana and Coconut)',
    'អកអំបុក',
    'ak ambok pounded rice with banana and coconut',
    'g',
    165.00, 2.20, 32.00, 3.80, 11.00, 1.50,
    CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
),
(
    'b1111111-1111-1111-1111-111111111122',
    'a1111111-1111-1111-1111-111111111101',
    'Pineapple Salad (Niam Mnoas)',
    'ញាំម្នាស់',
    'pineapple salad niam mnoas',
    'g',
    85.00, 1.50, 16.00, 2.20, 11.00, 2.00,
    CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
),
(
    'b1111111-1111-1111-1111-111111111123',
    'a1111111-1111-1111-1111-111111111104',
    'Num Ansom Chek (Banana Sticky Rice Cake)',
    'នំអន្សមចេក',
    'num ansom chek banana sticky rice cake',
    'g',
    195.00, 2.60, 38.00, 4.00, 12.00, 1.80,
    CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
),
(
    'b1111111-1111-1111-1111-111111111124',
    'a1111111-1111-1111-1111-111111111102',
    'Kuy Teav Kho (Dried Phnom Penh Noodles)',
    'គុយទាវខ',
    'kuy teav kho dried phnom penh noodles',
    'g',
    155.00, 7.00, 21.00, 4.50, 2.00, 1.00,
    CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
)
ON CONFLICT (normalized_name) DO NOTHING;
