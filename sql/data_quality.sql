-- 1. Volume

SELECT COUNT(*)
FROM cookie_cats_ab_result;

-- Результат: 90 189. Записей в CSV: 90 189. Расхождений не обнаружено.

-- 2. Completeness

SELECT COUNT(*) FILTER (WHERE userid IS NULL) as userid_null,
	COUNT(*) FILTER (WHERE version IS NULL) as version_null,
	COUNT(*) FILTER (WHERE sum_gamerounds IS NULL) as sum_gamerounds_null,
	COUNT(*) FILTER (WHERE retention_1 IS NULL) as retention_1_null,
	COUNT(*) FILTER (where  retention_7 IS NULL) as retention_7_null
FROM cookie_cats_ab_result;

-- Результат: NULL значений нет ни в одной колонке

-- 3. Uniqueness

SELECT COUNT(DISTINCT userid) = COUNT(userid) as userid_is_unique,
	(SELECT COALESCE(SUM(cnt), 0)
	FROM (SELECT COUNT(*) AS cnt
    	FROM cookie_cats_ab_result ccar
    	GROUP BY ccar.*
    	HAVING COUNT(*) > 1)
	) as cnt_full_duplicates_rows
FROM cookie_cats_ab_result;

-- Результат: все userid уникальный, полных дубликатов строк нет.

-- 4. Validity

SELECT COUNT(*)
FROM cookie_cats_ab_result
WHERE userid > 0 AND (version = 'gate_30' OR version = 'gate_40') AND sum_gamerounds >= 0;

-- Результат: 90 189. Количество валидных строк совпадает с общим количеством строк.

-- 5. Consistency

SELECT COUNT(*)
FROM cookie_cats_ab_result
WHERE sum_gamerounds = 0 AND (retention_1 = True OR retention_7 = True);

-- Результат: обнаружено 111 пользователей с нулевым количеством раундов и положительным Retention D1 или D7.
-- Такое сочетание возможно, если пользователь открывал игру, но не играл. Точное определение события возврата неизвестно, поэтому записи не исключаем.

-- 6. Group allocation

SELECT COUNT(userid) FILTER (WHERE version = 'gate_30') as cnt_users_gate_30,
	COUNT(userid) FILTER (WHERE version = 'gate_40') as cnt_users_gate_40,
	ROUND(COUNT(userid) FILTER (WHERE version = 'gate_30')::numeric / COUNT(userid), 4) as gate_30_share,
	ROUND(COUNT(userid) FILTER (WHERE version = 'gate_40')::numeric / COUNT(userid), 4) as gate_40_share
FROM cookie_cats_ab_result;

-- Результат: пользователей в группе с ограничением на 30 уровне: 44700, их доля от общего количества участников эксперимента: 0.4956;
-- пользователей в группе с ограничением на 40 уровне: 45489, их доля от общего количества участников эксперимента: 0.5044.

-- 7. Anomalies 

-- Описательные статистики количества сыгранных раундов
SELECT
    MIN(sum_gamerounds) AS min_rounds,
    MAX(sum_gamerounds) AS max_rounds,
    ROUND(AVG(sum_gamerounds), 2) AS avg_rounds,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY sum_gamerounds) AS median_rounds,
    PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY sum_gamerounds) AS p95,
    PERCENTILE_CONT(0.99) WITHIN GROUP (ORDER BY sum_gamerounds) AS p99,
    PERCENTILE_CONT(0.999) WITHIN GROUP (ORDER BY sum_gamerounds) AS p999
FROM cookie_cats_ab_result;

-- Просмотр пользователей с максимальной игровой активностью
SELECT *
FROM cookie_cats_ab_result
ORDER BY sum_gamerounds DESC NULLS LAST
LIMIT 20;

-- Результат: Среднее количество раундов: 51.87, медиана: 16.
-- Распределение имеет выраженную правостороннюю асимметрию.
-- Обнаружено экстремальное наблюдение: userid = 6390605, количество раундов = 49854. Второе по величине значение составляет 2961 раунд.
-- Максимальное значение превышает его почти в 17 раз. Такое количество раундов за 14 дней выглядит подозрительно.
-- Установить причину аномалии по имеющимся данным невозможно, поэтому запись сохраняем, но на этапе статистического анализа дополнительно проверим её влияние на результаты.