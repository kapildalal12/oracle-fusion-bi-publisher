SELECT gp.period_name
FROM   gl_periods gp
WHERE  gp.period_set_name        = 'DQE Monthly 13'
AND    gp.adjustment_period_flag = 'N'
ORDER BY
       CASE
           WHEN gp.period_year = EXTRACT(YEAR FROM SYSDATE) THEN 0
           ELSE 1
       END,
       gp.period_year,
       gp.start_date
