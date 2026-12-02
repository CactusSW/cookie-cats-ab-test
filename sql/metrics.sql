-- 1. Создаем VIEW с метриками экспермиента по группам

CREATE OR REPLACE VIEW experiment_metrics as (
	SELECT version,
		COUNT(userid) as users_count,
		SUM(retention_1::int) as retained_d1,
		SUM(retention_7::int) as retained_d7,
		SUM(retention_1::int) / COUNT(userid)::numeric as retention_d1,
		SUM(retention_7::int) / COUNT(userid)::numeric as retention_d7,
		AVG(sum_gamerounds) as avg_gamerounds,
		PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY sum_gamerounds) as median_gamerounds
	FROM cookie_cats_ab_result
	GROUP BY version
);

-- 2. Вывод метрик

SELECT * FROM experiment_metrics;

-- 3. Расчет абсолютного и относительного эффектов

SELECT
    m.metric,
    ROUND(m.control, 4) AS control,
    ROUND(m.treatment, 4) AS treatment,
    ROUND((m.treatment - m.control) * m.multiplier, 4) AS absolute_diff,
    ROUND((m.treatment - m.control) / m.control * 100, 2) AS relative_diff_pct
FROM experiment_metrics c
JOIN experiment_metrics t
    ON c.version = 'gate_30'
    AND t.version = 'gate_40'
CROSS JOIN LATERAL (
    VALUES
        ('retention_d1', c.retention_d1, t.retention_d1, 100),
        ('retention_d7', c.retention_d7, t.retention_d7, 100),
        ('avg_gamerounds', c.avg_gamerounds, t.avg_gamerounds, 1)
) AS m(metric, control, treatment, multiplier);

-- Предварительные выводы:
-- Retention D1 уменьшился на 0.59 п.п. (-1.32%),
-- Retention D7 уменьшился на 0.82 п.п. (-4.31%).
-- Среднее количество сыгранных раундов уменьшилось на 1.16 раунда (-2.21%), медианное — с 17 до 16.
-- Изменения метрик согласуются между собой.
-- Пока рекомендовать перенос ограничения вверх нельзя, поскольку статистическая значимость изменений еще не проверена, к тому же наблюдается отрицательный эффект.
