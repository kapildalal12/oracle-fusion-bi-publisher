SELECT   gp.period_name  AS period_label,
         gp.period_name  AS period_value
FROM     gl_periods gp
JOIN     gl_ledgers gl
         ON  gl.period_set_name       = gp.period_set_name
         AND gl.accounted_period_type = gp.period_type
         AND gl.ledger_category_code  = 'PRIMARY'
WHERE    gp.adjustment_period_flag = 'N'
GROUP BY gp.period_name
ORDER BY MAX(gp.start_date) DESC
