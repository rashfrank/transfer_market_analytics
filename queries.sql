-- =====================================================
-- QUERIES.SQL - 30 SQL ЗАПРОСОВ
-- =====================================================

-- БЛОК 1: SELECT с WHERE (5 шт)
-- ---------------------------------
-- 1. Игроки старше 30 лет дороже 10 млн €
SELECT name, age, market_value_euro/1e6 AS value_meur
FROM players WHERE age > 30 AND market_value_euro > 10e6;

-- 2. Нападающие с голами > 15
SELECT name, goals FROM players WHERE position = 'Forward' AND goals > 15;

-- 3. Полузащитники с ассистами > 10
SELECT name, assists FROM players WHERE position = 'Midfielder' AND assists > 10;

-- 4. Самые дорогие защитники
SELECT name, market_value_euro/1e6 FROM players 
WHERE position = 'Defender' ORDER BY market_value_euro DESC LIMIT 5;

-- 5. Игроки моложе 23 лет с потенциалом
SELECT name, age, market_value_euro/1e6 FROM players 
WHERE age < 23 AND market_value_euro > 5e6;

-- БЛОК 2: GROUP BY + HAVING (5 шт)
-- ---------------------------------
-- 6. Средняя стоимость по позициям
SELECT position, COUNT(*) AS players, ROUND(AVG(market_value_euro)/1e6,2) AS avg_value
FROM players GROUP BY position;

-- 7. Сумма голов по позициям
SELECT position, SUM(goals) AS total_goals, SUM(assists) AS total_assists
FROM players GROUP BY position;

-- 8. Позиции с голами > 1000
SELECT position, SUM(goals) FROM players GROUP BY position HAVING SUM(goals) > 1000;

-- 9. Бюджет стран
SELECT country, ROUND(SUM(budget_euro)/1e9,2) AS budget_brd FROM clubs GROUP BY country;

-- 10. Возрастные группы
SELECT CASE WHEN age <= 22 THEN '18-22' WHEN age <= 28 THEN '23-28' 
            WHEN age <= 33 THEN '29-33' ELSE '34+' END AS age_group,
       COUNT(*) AS cnt, ROUND(AVG(market_value_euro)/1e6,2) AS avg_value
FROM players GROUP BY age_group;

-- БЛОК 3: JOIN (10 шт)
-- ---------------------------------
-- 11. Информация о трансферах
SELECT p.name, c1.club_name AS from_club, c2.club_name AS to_club,
       ROUND(t.fee_euro/1e6,2) AS fee_meur, t.transfer_date
FROM transfers t
JOIN players p ON t.player_id = p.player_id
JOIN clubs c1 ON t.from_club_id = c1.club_id
JOIN clubs c2 ON t.to_club_id = c2.club_id LIMIT 20;

-- 12. Клубы-покупатели (топ-5)
SELECT c.club_name, COUNT(*) AS buys, ROUND(SUM(t.fee_euro)/1e6,2) AS spent
FROM clubs c JOIN transfers t ON c.club_id = t.to_club_id
GROUP BY c.club_id ORDER BY spent DESC LIMIT 5;

-- 13. Клубы-продавцы (топ-5)
SELECT c.club_name, COUNT(*) AS sells, ROUND(SUM(t.fee_euro)/1e6,2) AS earned
FROM clubs c JOIN transfers t ON c.club_id = t.from_club_id
GROUP BY c.club_id ORDER BY earned DESC LIMIT 5;

-- 14. Международные трансферы
SELECT COUNT(*) AS international, ROUND(AVG(t.fee_euro)/1e6,2) AS avg_fee
FROM transfers t JOIN clubs c1 ON t.from_club_id = c1.club_id
JOIN clubs c2 ON t.to_club_id = c2.club_id WHERE c1.country != c2.country;

-- 15. Внутренние трансферы
SELECT COUNT(*) AS domestic, ROUND(AVG(t.fee_euro)/1e6,2) AS avg_fee
FROM transfers t JOIN clubs c1 ON t.from_club_id = c1.club_id
JOIN clubs c2 ON t.to_club_id = c2.club_id WHERE c1.country = c2.country;

-- 16. Трансферы между странами (топ-10)
SELECT p.name, c1.country || ' → ' || c2.country AS move,
       ROUND(t.fee_euro/1e6,2) AS fee_meur
FROM transfers t JOIN players p ON t.player_id = p.player_id
JOIN clubs c1 ON t.from_club_id = c1.club_id
JOIN clubs c2 ON t.to_club_id = c2.club_id
ORDER BY t.fee_euro DESC LIMIT 10;

-- 17. Испанцы в Англии
SELECT p.name, c2.club_name, ROUND(t.fee_euro/1e6,2) AS fee
FROM transfers t JOIN players p ON t.player_id = p.player_id
JOIN clubs c1 ON t.from_club_id = c1.club_id
JOIN clubs c2 ON t.to_club_id = c2.club_id
WHERE c1.country = 'Spain' AND c2.country = 'England'
ORDER BY t.fee_euro DESC LIMIT 10;

-- 18. Самые активные клубы
SELECT c.club_name, COUNT(*) AS total_transfers
FROM clubs c JOIN transfers t ON c.club_id = t.to_club_id OR c.club_id = t.from_club_id
GROUP BY c.club_id ORDER BY total_transfers DESC LIMIT 10;

-- 19. Дорогие трансферы (>50 млн)
SELECT p.name, ROUND(t.fee_euro/1e6,2) AS fee_meur, t.transfer_date
FROM transfers t JOIN players p ON t.player_id = p.player_id
WHERE t.fee_euro > 50e6 ORDER BY t.fee_euro DESC;

-- 20. Эффективность игроков
SELECT p.name, p.position, p.goals + p.assists AS contributions,
       ROUND(p.market_value_euro/1e6,2) AS value,
       ROUND((p.goals + p.assists) / NULLIF(p.market_value_euro,0) * 1e6,2) AS efficiency
FROM players p WHERE p.goals + p.assists > 10
ORDER BY efficiency DESC LIMIT 10;

-- БЛОК 4: Оконные функции (5 шт)
-- ---------------------------------
-- 21. Ранжирование по голам внутри позиции
SELECT name, position, goals, RANK() OVER (PARTITION BY position ORDER BY goals DESC) AS rank
FROM players WHERE goals > 0 LIMIT 20;

-- 22. Топ-3 в каждой позиции
WITH ranked AS (SELECT name, position, market_value_euro/1e6 AS value,
       ROW_NUMBER() OVER (PARTITION BY position ORDER BY market_value_euro DESC) AS rn
FROM players) SELECT position, name, value FROM ranked WHERE rn <= 3;

-- 23. Накопительная сумма трансферов
SELECT transfer_date, ROUND(fee_euro/1e6,2) AS fee,
       ROUND(SUM(fee_euro) OVER (ORDER BY transfer_date)/1e6,2) AS cumulative
FROM transfers ORDER BY transfer_date LIMIT 20;

-- 24. Скользящее среднее стоимости по возрасту
SELECT age, ROUND(AVG(market_value_euro)/1e6,2) AS avg_value,
       ROUND(AVG(AVG(market_value_euro)) OVER (ORDER BY age ROWS BETWEEN 2 PRECEDING AND 2 FOLLOWING)/1e6,2) AS smooth
FROM players GROUP BY age ORDER BY age;

-- 25. Изменение цены трансфера (%)
SELECT transfer_id, ROUND(fee_euro/1e6,2) AS fee,
       ROUND(LAG(fee_euro/1e6) OVER (ORDER BY transfer_date),2) AS prev_fee,
       ROUND((fee_euro - LAG(fee_euro) OVER (ORDER BY transfer_date)) / 
             LAG(fee_euro) OVER (ORDER BY transfer_date) * 100,1) AS pct_change
FROM transfers WHERE LAG(fee_euro) OVER (ORDER BY transfer_date) IS NOT NULL LIMIT 20;

-- БЛОК 5: CTE и подзапросы (5 шт)
-- ---------------------------------
-- 26. Игроки дороже среднего на позиции
WITH avg_by_pos AS (SELECT position, AVG(market_value_euro) AS avg_val FROM players GROUP BY position)
SELECT p.name, p.position, ROUND(p.market_value_euro/1e6,2) AS value
FROM players p JOIN avg_by_pos ap ON p.position = ap.position
WHERE p.market_value_euro > ap.avg_val ORDER BY value DESC LIMIT 10;

-- 27. Самый дорогой трансфер каждого игрока
SELECT p.name, MAX(t.fee_euro)/1e6 AS max_fee
FROM players p JOIN transfers t ON p.player_id = t.player_id
GROUP BY p.name ORDER BY max_fee DESC LIMIT 10;

-- 28. Прибыльные трансферы
WITH last_transfer AS (SELECT DISTINCT ON (player_id) player_id, fee_euro, transfer_date
                       FROM transfers ORDER BY player_id, transfer_date DESC)
SELECT p.name, ROUND(l.fee_euro/1e6,2) AS bought_for,
       ROUND(p.market_value_euro/1e6,2) AS now_value,
       ROUND((p.market_value_euro - l.fee_euro)/1e6,2) AS profit
FROM players p JOIN last_transfer l ON p.player_id = l.player_id
WHERE p.market_value_euro > l.fee_euro ORDER BY profit DESC LIMIT 10;

-- 29. Убыточные трансферы
WITH last_transfer AS (SELECT DISTINCT ON (player_id) player_id, fee_euro, transfer_date
                       FROM transfers ORDER BY player_id, transfer_date DESC)
SELECT p.name, ROUND(l.fee_euro/1e6,2) AS bought_for,
       ROUND(p.market_value_euro/1e6,2) AS now_value,
       ROUND((l.fee_euro - p.market_value_euro)/1e6,2) AS loss
FROM players p JOIN last_transfer l ON p.player_id = l.player_id
WHERE p.market_value_euro < l.fee_euro ORDER BY loss DESC LIMIT 10;

-- 30. Итоговая статистика
SELECT 'Всего игроков' AS metric, COUNT(*)::text FROM players
UNION ALL SELECT 'Всего клубов', COUNT(*)::text FROM clubs
UNION ALL SELECT 'Всего трансферов', COUNT(*)::text FROM transfers
UNION ALL SELECT 'Средняя стоимость', ROUND(AVG(market_value_euro)/1e6,2)::text || ' млн €' FROM players
UNION ALL SELECT 'Всего голов', SUM(goals)::text FROM players
UNION ALL SELECT 'Всего ассистов', SUM(assists)::text FROM players;