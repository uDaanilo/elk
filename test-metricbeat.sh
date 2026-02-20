#!/bin/bash

echo "📊 Checking Metricbeat Status..."
echo ""

# Check if Metricbeat container is running
if ! docker-compose ps metricbeat | grep -q "Up"; then
    echo "❌ Metricbeat is not running!"
    echo "Start it with: docker-compose up -d metricbeat"
    exit 1
fi

echo "✅ Metricbeat is running"
echo ""

# Check Metricbeat logs
echo "📋 Recent Metricbeat logs:"
docker-compose logs --tail=20 metricbeat
echo ""

# Check if metrics are being sent to Elasticsearch
echo "🔍 Checking if metrics are in Elasticsearch..."
METRIC_COUNT=$(curl -s -u elastic:admin123 "http://localhost:9200/metricbeat-*/_count" | jq '.count' 2>/dev/null)

if [ -z "$METRIC_COUNT" ] || [ "$METRIC_COUNT" = "0" ]; then
    echo "⚠️  No metrics found yet. Wait a few moments for Metricbeat to send data."
else
    echo "✅ Found $METRIC_COUNT metric documents in Elasticsearch"
fi
echo ""

# Show recent Docker metrics
echo "🐳 Recent Docker container metrics:"
curl -s -u elastic:admin123 "http://localhost:9200/metricbeat-*/_search" \
  -H "Content-Type: application/json" \
  -d '{
    "size": 5,
    "sort": [{ "@timestamp": "desc" }],
    "query": {
      "bool": {
        "must": [
          { "term": { "metricset.name": "container" } }
        ]
      }
    },
    "_source": ["@timestamp", "container.name", "docker.cpu.total.pct", "docker.memory.usage.pct"]
  }' | jq '.hits.hits[]._source' 2>/dev/null || echo "No metrics available yet"

echo ""
echo ""
echo "🌐 View in Kibana:"
echo "   1. Open http://localhost:5601"
echo "   2. Go to Analytics → Dashboard"
echo "   3. Search for 'Docker' to see container metrics"
echo "   4. Or go to Observability → Infrastructure"
echo ""

# Show containers being monitored
echo "📦 Monitored containers:"
docker-compose ps --format "table {{.Service}}\t{{.Status}}"
echo ""
