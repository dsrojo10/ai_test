from fastapi import FastAPI, Query, HTTPException
from typing import Optional
import psycopg2
from psycopg2.extras import DictCursor
from datetime import date
import os

app = FastAPI(title="Ads Spend KPI API", description="API for ads spend metrics and KPI analysis")

# PostgreSQL connection parameters
DB_CONFIG = {
    "host": "localhost",
    "database": "marketing", 
    "user": "marketing_user",
    "password": "marketing_pass",
    "port": 5432
}

def get_db_connection():
    """Get PostgreSQL database connection"""
    try:
        conn = psycopg2.connect(**DB_CONFIG)
        return conn
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Database connection failed: {str(e)}")

@app.get("/")
def root():
    """Health check endpoint"""
    return {"status": "API is running", "endpoints": ["/metrics", "/kpi-comparison"]}

@app.get("/metrics")
def get_metrics(start: date = Query(...), end: date = Query(...)):
    """Get basic metrics for a date range"""
    query = '''
        SELECT
            SUM(spend) AS spend,
            SUM(conversions) AS conversions,
            SUM(conversions) * 100 AS revenue,
            CASE WHEN SUM(conversions) > 0 THEN SUM(spend) / SUM(conversions) ELSE NULL END AS cac,
            CASE WHEN SUM(spend) > 0 THEN (SUM(conversions) * 100.0) / SUM(spend) ELSE NULL END AS roas,
            COUNT(*) as records
        FROM ads_spend
        WHERE date::date BETWEEN %s AND %s
    '''
    
    with get_db_connection() as conn:
        with conn.cursor(cursor_factory=DictCursor) as cur:
            cur.execute(query, [str(start), str(end)])
            row = cur.fetchone()
    
    # Si no hay datos
    if not row or row['spend'] is None or row['records'] == 0:
        raise HTTPException(status_code=404, detail=f"No data found for range {start} to {end}")
    
    return {
        "period": {
            "start": str(start),
            "end": str(end)
        },
        "metrics": {
            "spend": round(float(row['spend']), 2) if row['spend'] is not None else None,
            "conversions": int(row['conversions']) if row['conversions'] is not None else None,
            "revenue": int(row['revenue']) if row['revenue'] is not None else None,
            "cac": round(float(row['cac']), 2) if row['cac'] is not None else None,
            "roas": round(float(row['roas']), 2) if row['roas'] is not None else None,
            "records": int(row['records'])
        }
    }

@app.get("/kpi-comparison")
def get_kpi_comparison(
    current_start: date = Query(..., description="Start date for current period"),
    current_end: date = Query(..., description="End date for current period"),
    prior_start: date = Query(..., description="Start date for prior period"),
    prior_end: date = Query(..., description="End date for prior period")
):
    """Compare KPIs between two periods with deltas"""
    
    query = '''
    WITH current_period AS (
        SELECT 
            platform,
            SUM(spend) as spend,
            SUM(conversions) as conversions,
            ROUND(CASE WHEN SUM(conversions) > 0 THEN SUM(spend) / SUM(conversions) ELSE 0 END, 2) as cac,
            ROUND(CASE WHEN SUM(spend) > 0 THEN (SUM(conversions) * 100) / SUM(spend) ELSE 0 END, 2) as roas,
            SUM(conversions) * 100 as revenue
        FROM ads_spend 
        WHERE date::date BETWEEN %s AND %s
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
        FROM ads_spend 
        WHERE date::date BETWEEN %s AND %s
        GROUP BY platform
    )
    SELECT 
        COALESCE(c.platform, p.platform) as platform,
        ROUND(COALESCE(c.spend, 0), 2) as current_spend,
        COALESCE(c.conversions, 0) as current_conversions,
        COALESCE(c.cac, 0) as current_cac,
        COALESCE(c.roas, 0) as current_roas,
        COALESCE(c.revenue, 0) as current_revenue,
        ROUND(COALESCE(p.spend, 0), 2) as prior_spend,
        COALESCE(p.conversions, 0) as prior_conversions,
        COALESCE(p.cac, 0) as prior_cac,
        COALESCE(p.roas, 0) as prior_roas,
        COALESCE(p.revenue, 0) as prior_revenue,
        CASE WHEN p.spend > 0 THEN ROUND(((COALESCE(c.spend, 0) - p.spend) / p.spend * 100), 1) ELSE 0 END as spend_change_pct,
        CASE WHEN p.conversions > 0 THEN ROUND(((COALESCE(c.conversions, 0) - p.conversions) / p.conversions * 100), 1) ELSE 0 END as conversions_change_pct,
        CASE WHEN p.cac > 0 AND c.cac > 0 THEN ROUND(((c.cac - p.cac) / p.cac * 100), 1) ELSE 0 END as cac_change_pct,
        CASE WHEN p.roas > 0 AND c.roas > 0 THEN ROUND(((c.roas - p.roas) / p.roas * 100), 1) ELSE 0 END as roas_change_pct
    FROM current_period c
    FULL OUTER JOIN prior_period p ON c.platform = p.platform
    ORDER BY COALESCE(c.spend, p.spend) DESC
    '''
    
    with get_db_connection() as conn:
        with conn.cursor(cursor_factory=DictCursor) as cur:
            cur.execute(query, [str(current_start), str(current_end), str(prior_start), str(prior_end)])
            rows = cur.fetchall()
    
    if not rows:
        raise HTTPException(status_code=404, detail="No data found for the specified periods")
    
    # Format results
    platforms = []
    for row in rows:
        platforms.append({
            "platform": row['platform'],
            "current_period": {
                "spend": float(row['current_spend']),
                "conversions": int(row['current_conversions']),
                "revenue": int(row['current_revenue']),
                "cac": float(row['current_cac']),
                "roas": float(row['current_roas'])
            },
            "prior_period": {
                "spend": float(row['prior_spend']),
                "conversions": int(row['prior_conversions']),
                "revenue": int(row['prior_revenue']),
                "cac": float(row['prior_cac']),
                "roas": float(row['prior_roas'])
            },
            "changes": {
                "spend_change_pct": float(row['spend_change_pct']),
                "conversions_change_pct": float(row['conversions_change_pct']),
                "cac_change_pct": float(row['cac_change_pct']),
                "roas_change_pct": float(row['roas_change_pct'])
            }
        })
    
    return {
        "comparison": {
            "current_period": {
                "start": str(current_start),
                "end": str(current_end)
            },
            "prior_period": {
                "start": str(prior_start),
                "end": str(prior_end)
            }
        },
        "platforms": platforms
    }

@app.get("/quick-kpi")
def get_quick_kpi():
    """Get last 30 days vs prior 30 days KPI comparison"""
    
    # Get date ranges automatically
    query_dates = '''
        SELECT 
            (SELECT MAX(date::date) FROM ads_spend) as max_date,
            (SELECT MAX(date::date) FROM ads_spend) - INTERVAL '30 days' as current_start,
            (SELECT MAX(date::date) FROM ads_spend) - INTERVAL '60 days' as prior_start,
            (SELECT MAX(date::date) FROM ads_spend) - INTERVAL '30 days' - INTERVAL '1 day' as prior_end
    '''
    
    with get_db_connection() as conn:
        with conn.cursor(cursor_factory=DictCursor) as cur:
            cur.execute(query_dates)
            dates = cur.fetchone()
    
    if not dates:
        raise HTTPException(status_code=404, detail="No data available")
    
    # Use the dates to call kpi_comparison
    return get_kpi_comparison(
        current_start=dates['current_start'].date(),
        current_end=dates['max_date'],
        prior_start=dates['prior_start'].date(),
        prior_end=dates['prior_end'].date()
    )

# Para correr: uvicorn main:app --reload --port 8000
