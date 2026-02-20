#!/bin/bash

echo "🧪 Testing Node.js ELK + APM Integration..."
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

# Test APM custom spans
echo "4️⃣  Testing APM custom spans (user endpoint)..."
for i in 1 2 3; do
  echo "   Fetching user $i..."
  curl -s http://localhost:3000/user/$i | jq '.' || echo "Failed"
done
echo ""
echo ""

# Test slow endpoint
echo "5️⃣  Testing slow endpoint (APM performance monitoring)..."
curl -s http://localhost:3000/slow | jq '.' || echo "Failed"
echo ""
echo ""

# Send info log
echo "6️⃣  Sending INFO log to Logstash..."
curl -s -X POST http://localhost:3000/log \
  -H "Content-Type: application/json" \
  -d '{"level": "info", "message": "Test info log from APM script", "data": {"test": true, "apm": "enabled"}}' | jq '.' || echo "Failed"
echo ""
echo ""

# Trigger standard error
echo "7️⃣  Triggering standard error (for logging)..."
curl -s http://localhost:3000/error | jq '.' || echo "Failed"
echo ""
echo ""

# Trigger APM error
echo "8️⃣  Triggering APM error (for APM error tracking)..."
curl -s http://localhost:3000/apm-error | jq '.' || echo "Failed"
echo ""
echo ""

echo "✅ Tests completed!"
echo ""
echo "📊 View data in Kibana:"
echo "   Kibana: http://localhost:5601"
echo ""
echo "   📈 APM Dashboard:"
echo "      1. Open Kibana"
echo "      2. Go to 'Observability' → 'APM'"
echo "      3. Select 'node-http-server' service"
echo "      4. View transactions, errors, and metrics"
echo ""
echo "   📋 Logs in Discover:"
echo "      1. Go to 'Discover'"
echo "      2. Search for: service:\"node-http-server\""
echo ""
echo "   ⚠️  Errors:"
echo "      1. In APM, click 'Errors' tab"
echo "      2. See captured errors with stack traces"
echo ""
