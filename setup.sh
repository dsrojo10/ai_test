#!/bin/bash

# Ads Spend Analytics - Setup Script
echo "🚀 Setting up Ads Spend Analytics Pipeline..."

# Check if Docker is running
if ! docker info > /dev/null 2>&1; then
    echo "❌ Docker is not running. Please start Docker first."
    exit 1
fi

# Start infrastructure
echo "📦 Starting Docker containers..."
docker compose up -d

# Wait for services to be ready
echo "⏳ Waiting for services to start..."
sleep 10

# Check PostgreSQL connection
echo "🔍 Checking PostgreSQL connection..."
docker exec ai_test-postgres-1 pg_isready -U marketing_user -d marketing
if [ $? -eq 0 ]; then
    echo "✅ PostgreSQL is ready"
else
    echo "❌ PostgreSQL connection failed"
    exit 1
fi

# Check n8n
echo "🔍 Checking n8n..."
if curl -s http://localhost:5679 > /dev/null; then
    echo "✅ n8n is ready at http://localhost:5679"
else
    echo "❌ n8n is not responding"
fi

# Install API dependencies
echo "📦 Installing API dependencies..."
if [ -d "venv" ]; then
    source venv/bin/activate
else
    python3 -m venv venv
    source venv/bin/activate
fi

pip install -r api/requirements.txt

echo ""
echo "🎉 Setup complete!"
echo ""
echo "Next steps:"
echo "1. Import n8n workflow:"
echo "   - Open http://localhost:5679"
echo "   - Import n8n_workflow/ads_spend_workflow.json"
echo "   - Execute workflow to load data"
echo ""
echo "2. Start API:"
echo "   cd api/"
echo "   uvicorn main:app --port 8001"
echo ""
echo "3. Test API:"
echo "   ./test_api.sh"
echo ""
echo "📊 Database: PostgreSQL at localhost:5432"
echo "🔧 n8n: http://localhost:5679"
echo "🚀 API will be at: http://localhost:8001"
