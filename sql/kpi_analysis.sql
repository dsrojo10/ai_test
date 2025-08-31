-- ====================================================================
-- KPI Analysis for Ads Spend Data
-- CAC (Customer Acquisition Cost) = spend / conversions
-- ROAS (Return on Ad Spend) = revenue / spend (revenue = conversions × 100)
-- ====================================================================

-- Define date parameters (modify these as needed)
\set start_date_current '2025-06-01'
\set end_date_current '2025-06-30'
\set start_date_prior '2025-05-01'
\set end_date_prior '2025-05-31'

-- Current Period KPIs
WITH current_period AS (
    SELECT 
        platform,
        SUM(spend) as total_spend,
        SUM(conversions) as total_conversions,
        SUM(clicks) as total_clicks,
        SUM(impressions) as total_impressions,
        -- CAC = spend / conversions
        CASE 
            WHEN SUM(conversions) > 0 THEN ROUND(SUM(spend) / SUM(conversions), 2)
            ELSE NULL 
        END as cac,
        -- ROAS = revenue / spend (revenue = conversions × 100)
        CASE 
            WHEN SUM(spend) > 0 THEN ROUND((SUM(conversions) * 100) / SUM(spend), 2)
            ELSE NULL 
        END as roas,
        -- Revenue calculation
        SUM(conversions) * 100 as revenue
    FROM ads_spend 
    WHERE date::date BETWEEN :'start_date_current' AND :'end_date_current'
    GROUP BY platform
),

-- Prior Period KPIs
prior_period AS (
    SELECT 
        platform,
        SUM(spend) as total_spend,
        SUM(conversions) as total_conversions,
        SUM(clicks) as total_clicks,
        SUM(impressions) as total_impressions,
        -- CAC = spend / conversions
        CASE 
            WHEN SUM(conversions) > 0 THEN ROUND(SUM(spend) / SUM(conversions), 2)
            ELSE NULL 
        END as cac,
        -- ROAS = revenue / spend (revenue = conversions × 100)
        CASE 
            WHEN SUM(spend) > 0 THEN ROUND((SUM(conversions) * 100) / SUM(spend), 2)
            ELSE NULL 
        END as roas,
        -- Revenue calculation
        SUM(conversions) * 100 as revenue
    FROM ads_spend 
    WHERE date::date BETWEEN :'start_date_prior' AND :'end_date_prior'
    GROUP BY platform
)

-- Final comparison with deltas
SELECT 
    COALESCE(c.platform, p.platform) as platform,
    
    -- Current Period Metrics
    COALESCE(c.total_spend, 0) as current_spend,
    COALESCE(c.total_conversions, 0) as current_conversions,
    COALESCE(c.revenue, 0) as current_revenue,
    c.cac as current_cac,
    c.roas as current_roas,
    
    -- Prior Period Metrics
    COALESCE(p.total_spend, 0) as prior_spend,
    COALESCE(p.total_conversions, 0) as prior_conversions,
    COALESCE(p.revenue, 0) as prior_revenue,
    p.cac as prior_cac,
    p.roas as prior_roas,
    
    -- Delta Calculations (% change)
    CASE 
        WHEN p.total_spend > 0 THEN 
            ROUND(((COALESCE(c.total_spend, 0) - p.total_spend) / p.total_spend * 100), 1)
        ELSE NULL 
    END as spend_change_pct,
    
    CASE 
        WHEN p.total_conversions > 0 THEN 
            ROUND(((COALESCE(c.total_conversions, 0) - p.total_conversions) / p.total_conversions * 100), 1)
        ELSE NULL 
    END as conversions_change_pct,
    
    CASE 
        WHEN p.cac > 0 AND c.cac IS NOT NULL THEN 
            ROUND(((c.cac - p.cac) / p.cac * 100), 1)
        ELSE NULL 
    END as cac_change_pct,
    
    CASE 
        WHEN p.roas > 0 AND c.roas IS NOT NULL THEN 
            ROUND(((c.roas - p.roas) / p.roas * 100), 1)
        ELSE NULL 
    END as roas_change_pct

FROM current_period c
FULL OUTER JOIN prior_period p ON c.platform = p.platform
ORDER BY COALESCE(c.total_spend, p.total_spend) DESC;
