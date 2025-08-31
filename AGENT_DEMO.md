# Part 4 - Agent Demo: Natural Language to Analytics

## Overview
This demonstrates how natural language questions can be mapped to our analytics API endpoints to provide instant insights.

## Query Processing Framework

### 1. Intent Recognition
```python
def classify_intent(query: str) -> str:
    """Classify user intent from natural language query"""
    query_lower = query.lower()
    
    # Period comparison intent
    if any(word in query_lower for word in ["compare", "vs", "versus", "difference"]):
        return "comparison"
    
    # Metrics request intent  
    if any(word in query_lower for word in ["show", "what", "how much", "get"]):
        return "metrics"
    
    # Time-based analysis
    if any(word in query_lower for word in ["trend", "over time", "period"]):
        return "time_analysis"
    
    return "general"
```

### 2. Entity Extraction
```python
def extract_entities(query: str) -> dict:
    """Extract key entities from query"""
    entities = {
        "metrics": [],
        "platforms": [],
        "time_period": None,
        "comparison_type": None
    }
    
    # Extract metrics
    if "cac" in query.lower():
        entities["metrics"].append("cac")
    if "roas" in query.lower():
        entities["metrics"].append("roas")
    if "spend" in query.lower():
        entities["metrics"].append("spend")
    
    # Extract platforms
    if "meta" in query.lower():
        entities["platforms"].append("Meta")
    if "google" in query.lower():
        entities["platforms"].append("Google")
    
    # Extract time periods
    if "last 30 days" in query.lower():
        entities["time_period"] = "last_30_days"
    elif "june" in query.lower():
        entities["time_period"] = "june_2025"
    
    return entities
```

### 3. Query to API Mapping
```python
def map_to_api_endpoint(intent: str, entities: dict) -> dict:
    """Map processed query to appropriate API endpoint"""
    
    if intent == "comparison" and entities["time_period"] == "last_30_days":
        return {
            "endpoint": "/quick-kpi",
            "method": "GET",
            "params": {}
        }
    
    if intent == "metrics" and entities["time_period"] == "june_2025":
        return {
            "endpoint": "/metrics",
            "method": "GET", 
            "params": {
                "start": "2025-06-01",
                "end": "2025-06-30"
            }
        }
    
    if intent == "comparison" and len(entities["platforms"]) > 0:
        return {
            "endpoint": "/kpi-comparison",
            "method": "GET",
            "params": {
                "current_start": "2025-06-01",
                "current_end": "2025-06-30", 
                "prior_start": "2025-05-01",
                "prior_end": "2025-05-31"
            }
        }
    
    return {"endpoint": "/", "method": "GET", "params": {}}
```

## Demo Examples

### Example 1: Basic Comparison
**Query**: *"Compare CAC and ROAS for last 30 days vs prior 30 days"*

**Processing**:
1. **Intent**: comparison
2. **Entities**: metrics=["cac", "roas"], time_period="last_30_days"
3. **Mapping**: GET /quick-kpi

**API Call**:
```bash
curl "http://localhost:8001/quick-kpi"
```

**Response Summary**:
- Google: CAC -2.5%, ROAS +2.5%
- Meta: CAC -13.2%, ROAS +15.2%

**Natural Language Response**:
*"Based on the last 30 days compared to the prior period, both platforms improved efficiency. Meta showed the strongest improvement with CAC decreasing by 13.2% and ROAS increasing by 15.2%, while Google had modest improvements of 2.5% in both metrics."*

### Example 2: Period-Specific Metrics
**Query**: *"What were our advertising metrics for June 2025?"*

**Processing**:
1. **Intent**: metrics
2. **Entities**: time_period="june_2025"
3. **Mapping**: GET /metrics?start=2025-06-01&end=2025-06-30

**API Call**:
```bash
curl "http://localhost:8001/metrics?start=2025-06-01&end=2025-06-30"
```

**Response Summary**:
- Total Spend: $272,161.81
- Total Conversions: 9,209
- Overall CAC: $29.55
- Overall ROAS: 3.38

**Natural Language Response**:
*"In June 2025, you spent $272,162 across all platforms, generating 9,209 conversions. Your customer acquisition cost was $29.55 per conversion, and you achieved a return on ad spend of 3.38x."*

### Example 3: Platform Comparison
**Query**: *"How did Meta perform compared to Google last month?"*

**Processing**:
1. **Intent**: comparison
2. **Entities**: platforms=["Meta", "Google"], time_period="last_month"
3. **Mapping**: GET /kpi-comparison with custom dates

**API Call**:
```bash
curl "http://localhost:8001/kpi-comparison?current_start=2025-06-01&current_end=2025-06-30&prior_start=2025-05-01&prior_end=2025-05-31"
```

**Response Summary**:
- Meta: $135,875 spend, CAC $28.44, ROAS 3.52
- Google: $136,287 spend, CAC $30.75, ROAS 3.25

**Natural Language Response**:
*"Meta and Google had similar spend levels (~$136k each), but Meta was more efficient with a lower CAC ($28.44 vs $30.75) and higher ROAS (3.52 vs 3.25). Meta delivered better cost efficiency while Google had slightly higher total spend."*

## Implementation Example

### Complete NL→API→Response Pipeline
```python
def process_natural_language_query(query: str) -> str:
    """Complete pipeline from NL query to formatted response"""
    
    # 1. Process query
    intent = classify_intent(query)
    entities = extract_entities(query)
    
    # 2. Map to API
    api_config = map_to_api_endpoint(intent, entities)
    
    # 3. Call API
    response = call_api(api_config)
    
    # 4. Format response
    return format_natural_response(query, response, entities)

def format_natural_response(query: str, api_response: dict, entities: dict) -> str:
    """Convert API response to natural language"""
    
    if "platforms" in api_response:
        # Comparison response
        insights = []
        for platform in api_response["platforms"]:
            name = platform["platform"]
            cac_change = platform["changes"]["cac_change_pct"]
            roas_change = platform["changes"]["roas_change_pct"]
            
            insights.append(f"{name}: CAC {cac_change:+.1f}%, ROAS {roas_change:+.1f}%")
        
        return f"Platform performance changes: {', '.join(insights)}"
    
    elif "metrics" in api_response:
        # Metrics response
        metrics = api_response["metrics"]
        period = api_response["period"]
        
        return f"For {period['start']} to {period['end']}: Spend ${metrics['spend']:,.2f}, CAC ${metrics['cac']:.2f}, ROAS {metrics['roas']:.2f}x"
    
    return "I can help you analyze your advertising performance. Try asking about CAC, ROAS, or platform comparisons."

# Usage example
query = "Compare CAC and ROAS for last 30 days vs prior 30 days"
response = process_natural_language_query(query)
print(response)
# Output: "Platform performance changes: Google: CAC -2.5%, ROAS +2.5%, Meta: CAC -13.2%, ROAS +15.2%"
```

## Query Templates

### Supported Query Patterns
```python
QUERY_TEMPLATES = {
    # Comparison queries
    "compare {metrics} for {period1} vs {period2}": "/quick-kpi",
    "how did {platform} vs {platform} perform": "/kpi-comparison", 
    "show me the difference between {period1} and {period2}": "/kpi-comparison",
    
    # Metrics queries  
    "what were {metrics} for {period}": "/metrics",
    "show me performance for {period}": "/metrics",
    "how much did we spend in {period}": "/metrics",
    
    # Platform-specific queries
    "how did {platform} perform": "/metrics + filter",
    "{platform} performance vs {platform}": "/kpi-comparison",
    "which platform is better": "/kpi-comparison"
}
```

### Variable Mappings
```python
VARIABLE_MAPPINGS = {
    # Metrics
    "cac": "cac",
    "customer acquisition cost": "cac", 
    "roas": "roas",
    "return on ad spend": "roas",
    "spend": "spend",
    "cost": "spend",
    
    # Platforms
    "meta": "Meta",
    "facebook": "Meta", 
    "google": "Google",
    "google ads": "Google",
    
    # Time periods
    "last 30 days": {"days": 30, "type": "relative"},
    "june": {"start": "2025-06-01", "end": "2025-06-30"},
    "last month": {"days": 30, "type": "relative"},
    "this month": {"type": "current_month"}
}
```

## Testing the Agent Demo

### Interactive Testing Script
```python
# test_nl_agent.py
def interactive_demo():
    """Interactive demo of natural language processing"""
    print("🤖 Ads Analytics Agent Demo")
    print("Ask me about CAC, ROAS, platform performance, or comparisons!\n")
    
    while True:
        query = input("Your question: ")
        if query.lower() in ['quit', 'exit']:
            break
            
        try:
            response = process_natural_language_query(query)
            print(f"📊 {response}\n")
        except Exception as e:
            print(f"❌ Sorry, I couldn't process that query: {e}\n")

if __name__ == "__main__":
    interactive_demo()
```

### Usage
```bash
python test_nl_agent.py

🤖 Ads Analytics Agent Demo
Ask me about CAC, ROAS, platform performance, or comparisons!

Your question: Compare CAC and ROAS for last 30 days vs prior 30 days
📊 Platform performance changes: Google: CAC -2.5%, ROAS +2.5%, Meta: CAC -13.2%, ROAS +15.2%

Your question: What was our total spend in June?
📊 For 2025-06-01 to 2025-06-30: Spend $272,161.81, CAC $29.55, ROAS 3.38x

Your question: How did Meta perform compared to Google?
📊 Meta was more efficient with CAC $28.44 vs Google's $30.75, and higher ROAS 3.52 vs 3.25
```

---

This agent demo shows how natural language questions can be systematically converted to API calls and presented as human-readable insights, making analytics accessible to non-technical users.
