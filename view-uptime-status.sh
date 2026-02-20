#!/bin/bash

echo "📊 Viewing Heartbeat Monitor Status..."
echo ""

# Show current status of all monitors
echo "Current Monitor Status:"
echo "======================="
curl -s -u elastic:admin123 "http://localhost:9200/heartbeat-*/_search?size=0&pretty" \
  -H "Content-Type: application/json" \
  -d '{
    "aggs": {
      "monitors": {
        "terms": {
          "field": "monitor.name.keyword",
          "size": 10
        },
        "aggs": {
          "latest_status": {
            "top_hits": {
              "size": 1,
              "sort": [{"@timestamp": "desc"}],
              "_source": ["monitor.status", "@timestamp", "monitor.duration.us", "url.full"]
            }
          },
          "avg_response_time_ms": {
            "avg": {
              "field": "monitor.duration.us",
              "script": {
                "source": "_value / 1000"
              }
            }
          },
          "uptime_percentage": {
            "value_count": {
              "field": "monitor.status.keyword"
            }
          }
        }
      }
    }
  }' 2>/dev/null | grep -E '(key|status|timestamp|duration|full)' | sed 's/^[ ]*/  /'

echo ""
echo ""
echo "📈 Monitor Statistics (Last Hour):"
echo "===================================="
curl -s -u elastic:admin123 "http://localhost:9200/heartbeat-*/_search?size=0&pretty" \
  -H "Content-Type: application/json" \
  -d '{
    "query": {
      "range": {
        "@timestamp": {
          "gte": "now-1h"
        }
      }
    },
    "aggs": {
      "monitors": {
        "terms": {
          "field": "monitor.name.keyword"
        },
        "aggs": {
          "up_count": {
            "filter": {
              "term": {"monitor.status": "up"}
            }
          },
          "down_count": {
            "filter": {
              "term": {"monitor.status": "down"}
            }
          },
          "avg_response": {
            "avg": {
              "field": "monitor.duration.us"
            }
          }
        }
      }
    }
  }' 2>/dev/null | python3 -c "
import sys, json
try:
    data = json.load(sys.stdin)
    for bucket in data['aggregations']['monitors']['buckets']:
        name = bucket['key']
        total = bucket['doc_count']
        up = bucket['up_count']['doc_count']
        down = bucket['down_count']['doc_count']
        avg_us = bucket.get('avg_response', {}).get('value', 0)
        avg_ms = avg_us / 1000 if avg_us else 0
        uptime_pct = (up / total * 100) if total > 0 else 0
        status = '✅' if down == 0 else '⚠️'
        print(f'{status} {name:20s} | Uptime: {uptime_pct:5.1f}% | Avg: {avg_ms:6.1f}ms | Checks: {total}')
except:
    print('Error parsing data')
"

echo ""
echo ""
echo "🌐 View in Kibana:"
echo "   1. Open http://localhost:5601"
echo "   2. Go to Analytics → Discover"
echo "   3. Select 'Heartbeat Uptime' data view"
echo "   4. Use KQL queries like:"
echo "      - monitor.name: \"Elasticsearch\""
echo "      - monitor.status: \"down\""
echo "      - monitor.duration.us > 100000  (response > 100ms)"
echo ""
echo "💡 To create a dashboard:"
echo "   1. Go to Analytics → Dashboard → Create dashboard"
echo "   2. Add visualizations using heartbeat-* index"
echo "   3. Suggested visualizations:"
echo "      - Table: monitor.name, latest monitor.status, avg monitor.duration.us"
echo "      - Line chart: Response times over time per monitor"
echo "      - Metric: Count of 'down' status monitors"
echo ""
