#!/bin/bash

echo "💓 Checking Heartbeat Status..."
echo ""

# Check if Heartbeat container is running
if ! docker-compose ps heartbeat | grep -q "Up"; then
    echo "❌ Heartbeat is not running!"
    echo "Start it with: docker-compose up -d heartbeat"
    exit 1
fi

echo "✅ Heartbeat is running"
echo ""

# Check Heartbeat logs
echo "📋 Recent Heartbeat logs:"
docker-compose logs --tail=15 heartbeat
echo ""

# Check if uptime data is being sent to Elasticsearch
echo "🔍 Checking if uptime data is in Elasticsearch..."
UPTIME_COUNT=$(curl -s -u elastic:admin123 "http://localhost:9200/heartbeat-*/_count" | jq '.count' 2>/dev/null)

if [ -z "$UPTIME_COUNT" ] || [ "$UPTIME_COUNT" = "0" ]; then
    echo "⚠️  No uptime data found yet. Wait a few moments for Heartbeat to send data."
else
    echo "✅ Found $UPTIME_COUNT uptime check documents in Elasticsearch"
fi
echo ""

# Show recent uptime checks
echo "📊 Recent uptime checks:"
curl -s -u elastic:admin123 "http://localhost:9200/heartbeat-*/_search" \
  -H "Content-Type: application/json" \
  -d '{
    "size": 10,
    "sort": [{ "@timestamp": "desc" }],
    "query": {
      "match_all": {}
    },
    "_source": ["@timestamp", "monitor.name", "monitor.status", "monitor.duration.us"]
  }' | jq -r '.hits.hits[] | "\(.fields["@timestamp"][0]) - \(._source["monitor.name"]) - Status: \(._source["monitor.status"]) - Duration: \(._source["monitor.duration.us"] // 0 / 1000)ms"' 2>/dev/null || echo "No uptime data available yet"

echo ""
echo ""

# Show monitor summary
echo "📈 Monitor Status Summary:"
curl -s -u elastic:admin123 "http://localhost:9200/heartbeat-*/_search" \
  -H "Content-Type: application/json" \
  -d '{
    "size": 0,
    "aggs": {
      "monitors": {
        "terms": {
          "field": "monitor.name.keyword",
          "size": 10
        },
        "aggs": {
          "status": {
            "terms": {
              "field": "monitor.status.keyword"
            }
          },
          "avg_duration": {
            "avg": {
              "field": "monitor.duration.us"
            }
          }
        }
      }
    }
  }' | jq -r '.aggregations.monitors.buckets[] | "  \(.key): \(.status.buckets[0].key) (\(.doc_count) checks, avg: \(.avg_duration.value / 1000 | round)ms)"' 2>/dev/null || echo "  No summary available yet"

echo ""
echo ""
echo "🌐 View in Kibana:"
echo "   1. Open http://localhost:5601"
echo "   2. Go to Observability → Uptime"
echo "   3. Or Analytics → Dashboard → Search for 'Heartbeat'"
echo ""
echo "📝 Monitored Services:"
echo "   - Elasticsearch (http://elasticsearch:9200)"
echo "   - Kibana (http://kibana:5601)"
echo "   - APM Server (http://apm-server:8200)"
echo "   - Node.js App (http://node-app:3000/health)"
echo "   - Logstash (tcp://logstash:5000)"
echo ""
