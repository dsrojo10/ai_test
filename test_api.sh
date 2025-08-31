#!/bin/bash
cd /home/dsrojo10/ai_test/api

echo "Testing API endpoints..."

# Start API in background
/home/dsrojo10/ai_test/venv/bin/python -m uvicorn main:app --port 8001 --host 127.0.0.1 &
API_PID=$!

# Wait for API to start
sleep 3

echo "=== Testing root endpoint ==="
curl -s "http://127.0.0.1:8001/" | python3 -m json.tool

echo -e "\n=== Testing quick-kpi endpoint ==="
curl -s "http://127.0.0.1:8001/quick-kpi" | python3 -m json.tool

echo -e "\n=== Testing metrics endpoint ==="
curl -s "http://127.0.0.1:8001/metrics?start=2025-06-01&end=2025-06-30" | python3 -m json.tool

echo -e "\n=== Testing kpi-comparison endpoint ==="
curl -s "http://127.0.0.1:8001/kpi-comparison?current_start=2025-06-01&current_end=2025-06-30&prior_start=2025-05-01&prior_end=2025-05-31" | python3 -m json.tool

# Stop API
kill $API_PID
echo -e "\n=== API tests completed ==="
