-- ====================================================================
-- Quick KPI Comparison: Last 30 days vs Prior 30 days
-- Usage: psql -U marketing_user -d marketing -f kpi_quick_comparison.sql
-- ====================================================================

WITH date_ranges AS (
    SELECT 
        (SELECT MAX(date::date) FROM ads_spend) as max_date,
        (SELECT MAX(date::date) FROM ads_spend) - INTERVAL '30 days' as current_start,
        (SELECT MAX(date::date) FROM ads_spend) - INTERVAL '60 days' as prior_start,
        (SELECT MAX(date::date) FROM ads_spend) - INTERVAL '30 days' - INTERVAL '1 day' as prior_end
),

current_period AS (
    SELECT 
        platform,
        SUM(spend) as spend,
        SUM(conversions) as conversions,
        ROUND(CASE WHEN SUM(conversions) > 0 THEN SUM(spend) / SUM(conversions) ELSE 0 END, 2) as cac,
        ROUND(CASE WHEN SUM(spend) > 0 THEN (SUM(conversions) * 100) / SUM(spend) ELSE 0 END, 2) as roas,
        SUM(conversions) * 100 as revenue
    FROM ads_spend, date_ranges 
    WHERE date::date BETWEEN date_ranges.current_start AND date_ranges.max_date
    GROUP BY platform
),

prior_period AS (
    SELECT 
        platform,
        SUM(spend) as spend,
        SUM(conversions) as conversions,
        ROUND(CASE WHEN SUM(conversions) > 0 THEN SUM(spend) / SUM(conversions) ELSE 0 END, 2) as cac,
        ROUND(CASE WHEN SUM(spend) > 0 THEN (SUM(conversions) * 100) / SUM(spend) ELSE 0 END, 2) as roas,
        SUM(conversions) * 100 as revenue
    FROM ads_spend, date_ranges 
    WHERE date::date BETWEEN date_ranges.prior_start AND date_ranges.prior_end
    GROUP BY platform
)

SELECT 
    COALESCE(c.platform, p.platform) as platform,
    
    -- Current metrics
    ROUND(COALESCE(c.spend, 0), 2) as current_spend,
    COALESCE(c.conversions, 0) as current_conversions,
    COALESCE(c.cac, 0) as current_cac,
    COALESCE(c.roas, 0) as current_roas,
    
    -- Prior metrics
    ROUND(COALESCE(p.spend, 0), 2) as prior_spend,
    COALESCE(p.conversions, 0) as prior_conversions,
    COALESCE(p.cac, 0) as prior_cac,
    COALESCE(p.roas, 0) as prior_roas,
    
    -- Changes (%)
    CASE 
        WHEN p.spend > 0 THEN ROUND(((COALESCE(c.spend, 0) - p.spend) / p.spend * 100), 1)
        ELSE 0 
    END as spend_change_pct,
    
    CASE 
        WHEN p.cac > 0 AND c.cac > 0 THEN ROUND(((c.cac - p.cac) / p.cac * 100), 1)
        ELSE 0 
    END as cac_change_pct,
    
    CASE 
        WHEN p.roas > 0 AND c.roas > 0 THEN ROUND(((c.roas - p.roas) / p.roas * 100), 1)
        ELSE 0 
    END as roas_change_pct

FROM current_period c
FULL OUTER JOIN prior_period p ON c.platform = p.platform
ORDER BY COALESCE(c.spend, p.spend) DESC;
