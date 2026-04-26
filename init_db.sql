-- =====================================================
-- INIT_DB.SQL - СОЗДАНИЕ БАЗЫ ДАННЫХ И ТАБЛИЦ
-- Выполнить в pgAdmin перед запуском main.py
-- =====================================================

-- 1. СОЗДАЕМ БАЗУ ДАННЫХ
CREATE DATABASE transfer_market;

-- 2. ПОДКЛЮЧАЕМСЯ К НОВОЙ БАЗЕ
-- \c transfer_market;

-- 3. УДАЛЯЕМ СТАРЫЕ ТАБЛИЦЫ
DROP TABLE IF EXISTS transfers CASCADE;
DROP TABLE IF EXISTS players CASCADE;
DROP TABLE IF EXISTS clubs CASCADE;

-- 4. СОЗДАЕМ ТАБЛИЦЫ
CREATE TABLE clubs (
    club_id SERIAL PRIMARY KEY,
    club_name VARCHAR(100) NOT NULL,
    country VARCHAR(50) NOT NULL,
    budget_euro DECIMAL(12,2)
);

CREATE TABLE players (
    player_id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    age INTEGER CHECK (age BETWEEN 16 AND 45),
    position VARCHAR(20) CHECK (position IN ('Forward', 'Midfielder', 'Defender', 'Goalkeeper')),
    goals INTEGER DEFAULT 0,
    assists INTEGER DEFAULT 0,
    matches INTEGER DEFAULT 0,
    market_value_euro DECIMAL(12,2)
);

CREATE TABLE transfers (
    transfer_id SERIAL PRIMARY KEY,
    player_id INTEGER REFERENCES players(player_id),
    from_club_id INTEGER REFERENCES clubs(club_id),
    to_club_id INTEGER REFERENCES clubs(club_id),
    transfer_date DATE,
    fee_euro DECIMAL(15,2),
    contract_years INTEGER
);

-- 5. ЗАПОЛНЯЕМ КЛУБЫ (50 штук)
INSERT INTO clubs (club_name, country, budget_euro) VALUES
('Real Madrid', 'Spain', 850000000),
('Barcelona', 'Spain', 720000000),
('Atletico Madrid', 'Spain', 380000000),
('Sevilla', 'Spain', 210000000),
('Valencia', 'Spain', 180000000),
('Manchester City', 'England', 950000000),
('Manchester United', 'England', 890000000),
('Chelsea', 'England', 780000000),
('Liverpool', 'England', 760000000),
('Arsenal', 'England', 650000000),
('Tottenham', 'England', 580000000),
('Bayern Munich', 'Germany', 820000000),
('Borussia Dortmund', 'Germany', 450000000),
('RB Leipzig', 'Germany', 320000000),
('Bayer Leverkusen', 'Germany', 280000000),
('Juventus', 'Italy', 550000000),
('Inter Milan', 'Italy', 520000000),
('AC Milan', 'Italy', 480000000),
('Napoli', 'Italy', 420000000),
('AS Roma', 'Italy', 350000000),
('Paris SG', 'France', 900000000),
('Marseille', 'France', 310000000),
('Monaco', 'France', 290000000),
('Lyon', 'France', 270000000),
('Lille', 'France', 230000000);

-- Добавляем еще 25 клубов
INSERT INTO clubs (club_name, country, budget_euro)
SELECT 
    'Club ' || generate_series(26, 50),
    (ARRAY['Spain', 'England', 'Germany', 'Italy', 'France'])[floor(random() * 5 + 1)],
    random() * 500000000 + 50000000
FROM generate_series(1, 25);

-- 6. ЗАПОЛНЯЕМ ИГРОКОВ (1000 штук)
INSERT INTO players (name, age, position, goals, assists, matches, market_value_euro)
SELECT 
    'Player ' || generate_series,
    floor(random() * 20 + 17)::int,
    (ARRAY['Forward', 'Midfielder', 'Defender', 'Goalkeeper'])[floor(random() * 4 + 1)],
    floor(random() * 25)::int,
    floor(random() * 18)::int,
    floor(random() * 35 + 10)::int,
    (random() * 80000000 + 500000)::int
FROM generate_series(1, 1000);

-- 7. ЗАПОЛНЯЕМ ТРАНСФЕРЫ
INSERT INTO transfers (player_id, from_club_id, to_club_id, transfer_date, fee_euro, contract_years)
SELECT 
    p.player_id,
    c1.club_id,
    c2.club_id,
    CURRENT_DATE - (random() * 1825)::int * INTERVAL '1 day',
    p.market_value_euro * (0.5 + random()),
    floor(random() * 4 + 1)::int
FROM players p
CROSS JOIN LATERAL (SELECT club_id FROM clubs ORDER BY random() LIMIT 1) c1
CROSS JOIN LATERAL (SELECT club_id FROM clubs WHERE club_id != c1.club_id ORDER BY random() LIMIT 1) c2
WHERE random() < 0.7;

-- 8. ПРОВЕРКА
SELECT 'clubs' AS table_name, COUNT(*) FROM clubs
UNION ALL
SELECT 'players', COUNT(*) FROM players
UNION ALL
SELECT 'transfers', COUNT(*) FROM transfers;