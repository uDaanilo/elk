#!/bin/bash

echo "🧪 Testing Node.js ELK Integration..."
echo ""

# Test basic endpoint
echo "1️⃣  Testing home endpoint..."
curl -s http://localhost:3000 | jq '.' || echo "Failed to connect"
echo ""
echo ""

# Test health check
echo "2️⃣  Testing health check..."
curl -s http://localhost:3000/health | jq '.' || echo "Failed"
echo ""
echo ""

# Test users endpoint
echo "3️⃣  Getting users..."
curl -s http://localhost:3000/users | jq '.' || echo "Failed"
echo ""
echo ""

# Send info log
echo "4️⃣  Sending INFO log to Logstash..."
curl -s -X POST http://localhost:3000/log \
  -H "Content-Type: application/json" \
  -d '{"level": "info", "message": "Test info log from script", "data": {"test": true}}' | jq '.' || echo "Failed"
echo ""
echo ""

# Send warning log
echo "5️⃣  Sending WARNING log to Logstash..."
curl -s -X POST http://localhost:3000/log \
  -H "Content-Type: application/json" \
  -d '{"level": "warn", "message": "Test warning log", "data": {"userId": 123}}' | jq '.' || echo "Failed"
echo ""
echo ""

# Trigger error
echo "6️⃣  Triggering error (for testing error logging)..."
curl -s http://localhost:3000/error | jq '.' || echo "Failed"
echo ""
echo ""

echo "✅ Tests completed!"
echo ""
echo "📊 View logs in Kibana:"
echo "   1. Open http://localhost:5601"
echo "   2. Go to Discover"
echo "   3. Search for: service:\"node-http-server\""
echo ""
