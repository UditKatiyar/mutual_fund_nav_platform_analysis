-- Gold: one row per fund with returns, rank, risk and SIP results.
-- The dashboard reads from this table.

CREATE OR REPLACE TABLE workspace.mf.gold_fund_summary AS
SELECT r.scheme_code, r.scheme_name, r.fund_house, r.return_3y_pct,
       r.asset_class, r.category_clean,
       r.latest_date, r.latest_nav,
       r.return_1m_pct, r.return_3m_pct, r.return_6m_pct, r.return_1y_pct,
       r.rank_in_category, r.funds_in_category, r.category_avg_1y_pct,
       round(r.return_1y_pct - r.category_avg_1y_pct, 2) AS vs_category_pct,
       k.volatility_pct, k.max_drawdown_pct,
       s.sip_value, s.sip_gain_pct, s.lumpsum_value
FROM workspace.mf.gold_category_ranking r
LEFT JOIN workspace.mf.gold_scheme_risk k ON k.scheme_code = r.scheme_code
LEFT JOIN workspace.mf.gold_sip_returns s ON s.scheme_code = r.scheme_code;
