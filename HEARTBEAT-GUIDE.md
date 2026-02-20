# Heartbeat Uptime Monitoring Guide

This guide explains how Heartbeat monitors the availability and response times of all services in the ELK stack.

## What is Heartbeat?

Heartbeat is a lightweight uptime monitoring daemon that periodically checks the availability of your services. It pings your services and measures response times, helping you:

- **Monitor Uptime**: Track if services are up or down
- **Measure Performance**: Monitor response times and latency
- **Alert on Issues**: Get notified when services become unavailable
- **Historical Data**: View uptime trends over time

## Monitored Services

Heartbeat monitors all key services in this stack:

### HTTP Monitors

1. **Elasticsearch** (`http://elasticsearch:9200`)
   - Checks every 10 seconds
   - Requires authentication (elastic/admin123)
   - Expected status: 200 OK

2. **Kibana** (`http://kibana:5601/api/status`)
   - Checks every 10 seconds
   - Requires authentication
   - Expected status: 200 OK

3. **APM Server** (`http://apm-server:8200`)
   - Checks every 10 seconds
   - Expected status: 200 OK

4. **Node.js Application** (`http://node-app:3000/health`)
   - Checks every 10 seconds
   - Expected status: 200 OK
   - Additional check: Response body must contain `"status":"healthy"`

### TCP Monitors

1. **Logstash** (`tcp://logstash:5000`)
   - Checks if TCP port 5000 is accepting connections
   - Checks every 10 seconds

## Viewing Uptime Data in Kibana

### Initial Setup (Required)

**First time only**: Create a data view for Heartbeat data:

1. Open Kibana at http://localhost:5601
2. Go to **Stack Management** (hamburger menu → Management → Stack Management)
3. Click **Data Views** (under Kibana section)
4. Click **Create data view**
5. Configure:
   - **Name**: `Heartbeat Uptime`
   - **Index pattern**: `heartbeat-*`
   - **Timestamp field**: `@timestamp`
6. Click **Save data view to Kibana**

### Uptime App (Recommended)

1. Open Kibana at http://localhost:5601
2. Navigate to **Observability** → **Uptime**
3. You'll see:
   - **Monitor list** with status indicators (up/down)
   - **Response time charts** for each monitor
   - **Overall availability** percentage
   - **Duration trends** over time

### Uptime Dashboards

1. Go to **Analytics** → **Dashboard**
2. Search for "Heartbeat" or "Uptime"
3. Pre-built dashboards include:
   - HTTP monitoring overview
   - Response time analysis
   - Availability trends

### Custom Queries

Search uptime data in **Analytics** → **Discover**:

1. Create a data view for `heartbeat-*` index pattern
2. Example queries:
   ```
   # Find all down events
   monitor.status: "down"
   
   # Check specific monitor
   monitor.name: "Elasticsearch"
   
   # High response time (> 1 second)
   monitor.duration.us > 1000000
   
   # Recent checks
   @timestamp: [now-5m TO now]
   ```

## Key Metrics

### Fields in Heartbeat Data

- **@timestamp**: When the check was performed
- **monitor.id**: Unique monitor identifier
- **monitor.name**: Human-readable monitor name
- **monitor.type**: `http` or `tcp`
- **monitor.status**: `up` or `down`
- **monitor.duration.us**: Response time in microseconds
- **url.full**: Full URL that was checked (for HTTP monitors)
- **http.response.status_code**: HTTP status code received

### Response Time Metrics

Convert microseconds to milliseconds:
```
monitor.duration.us / 1000 = milliseconds
```

Typical good response times:
- Elasticsearch: < 100ms
- Kibana: < 200ms
- APM Server: < 50ms
- Node.js App: < 100ms
- Logstash (TCP): < 10ms

## Setting Up Alerts

### Create Uptime Alert Rules

1. Go to **Observability** → **Uptime**
2. Click **Alerts and rules**
3. Create new rule:

**Monitor Status Alert**:
- Trigger: When monitor is down
- Conditions: `monitor.status is down`
- Time window: Check every 1 minute
- Alert when: Down for 2 consecutive checks

**High Response Time Alert**:
- Trigger: When response time is high
- Conditions: `monitor.duration.us > 1000000` (1 second)
- Time window: Check every 5 minutes
- Alert when: Average latency exceeds threshold

### Alert Actions

Configure actions when alerts trigger:
- Send email notifications
- Post to Slack/Teams
- Create Jira tickets
- Trigger webhooks

## Testing Heartbeat

Run the test script to verify Heartbeat is working:

```bash
./test-heartbeat.sh
```

This will show:
- Heartbeat container status
- Recent logs
- Number of uptime checks in Elasticsearch
- Recent uptime check results
- Monitor status summary with average response times

## Troubleshooting

### No Uptime Data

**Problem**: `heartbeat-*` indices are empty

**Solutions**:
```bash
# Check if Heartbeat is running
docker-compose ps heartbeat

# View Heartbeat logs
docker-compose logs heartbeat

# Check for errors
docker-compose logs heartbeat | grep -i error

# Restart Heartbeat
docker-compose restart heartbeat
```

### Monitors Showing as Down

**Problem**: All or some monitors show as "down"

**Common causes**:

1. **Service not ready**: Wait for all services to fully start
   ```bash
   docker-compose ps  # Check all services are healthy
   ```

2. **Network issues**: Ensure all containers are on the same network
   ```bash
   docker network inspect elk_elk
   ```

3. **Authentication failures**: Check credentials in heartbeat.yml
   - Elasticsearch/Kibana monitors use `elastic:admin123`
   - Base64 encoded as `ZWxhc3RpYzphZG1pbjEyMw==`

### High Response Times

**Problem**: Response times are abnormally high

**Investigation**:

1. **Check container resources**:
   ```bash
   docker stats
   ```

2. **Review Metricbeat data**: High CPU/memory usage affects response time

3. **Check Elasticsearch performance**:
   ```bash
   curl -u elastic:admin123 "http://localhost:9200/_cluster/health?pretty"
   ```

### Authentication Errors

**Problem**: `401 Unauthorized` in Heartbeat logs

**Fix**: Update Base64 encoded credentials in `heartbeat/heartbeat.yml`:

```bash
# Generate new Base64 credential
echo -n "elastic:admin123" | base64
# Output: ZWxhc3RpYzphZG1pbjEyMw==
```

## Configuration

### Adding New Monitors

Edit `heartbeat/heartbeat.yml`:

```yaml
# Add new HTTP monitor
- type: http
  id: my-service-monitor
  name: My Service
  urls: ["http://my-service:8080/health"]
  schedule: '@every 10s'
  check.response:
    status: [200]

# Add new TCP monitor
- type: tcp
  id: database-monitor
  name: Database
  hosts: ["database:5432"]
  schedule: '@every 30s'
```

After adding monitors:
```bash
docker-compose restart heartbeat
```

### Changing Check Frequency

Modify the `schedule` field:

```yaml
schedule: '@every 5s'   # Every 5 seconds (very frequent)
schedule: '@every 30s'  # Every 30 seconds (balanced)
schedule: '@every 1m'   # Every minute (less frequent)
```

**Note**: More frequent checks = more data but also more load

## Performance Impact

Heartbeat is lightweight:
- **CPU**: < 1% (minimal)
- **Memory**: ~30-50 MB
- **Network**: Small HTTP/TCP requests every 10 seconds
- **Storage**: ~1-5 MB per day in Elasticsearch

### Index Management

Heartbeat uses ILM (Index Lifecycle Management):
- Daily indices: `heartbeat-8.11.1-2026.02.19`
- Auto-rollover when indices get large
- Data retention: 30 days (default)

To check index sizes:
```bash
curl -u elastic:admin123 "http://localhost:9200/_cat/indices/heartbeat-*?v&h=index,docs.count,store.size&s=index:desc"
```

## Best Practices

### 1. Monitor Critical Paths
Focus on user-facing endpoints and critical dependencies

### 2. Set Appropriate Intervals
- Critical services: 10-30 seconds
- Internal services: 1-5 minutes
- External services: 5-15 minutes

### 3. Use Health Endpoints
Monitor dedicated `/health` endpoints that check:
- Database connectivity
- External API availability
- Service readiness

### 4. Alert Thoughtfully
- Avoid alert fatigue
- Require multiple failures before alerting
- Use escalation policies

### 5. Track Response Time Trends
- Set baselines for normal response times
- Alert on significant deviations
- Investigate gradual degradation

## Integration with Other Components

### APM Integration
Correlate uptime issues with APM traces:
- When Heartbeat detects slowness, check APM for bottlenecks
- Use same time ranges in both tools

### Metricbeat Integration
Cross-reference with system metrics:
- High response time + high CPU = performance issue
- Service down + out of memory = resource exhaustion

### Logs Integration
Search logs when uptime issues occur:
- Find error messages at failure time
- Debug authentication issues
- Investigate connectivity problems

## Quick Reference

### Test Heartbeat
```bash
./test-heartbeat.sh
```

### View Uptime in Kibana
- **Observability** → **Uptime**
- **Analytics** → **Dashboard** → Search "Heartbeat"

### Check Heartbeat Status
```bash
docker-compose logs heartbeat --tail=20
```

### Restart Heartbeat
```bash
docker-compose restart heartbeat
```

### View All Monitors
```bash
curl -u elastic:admin123 "http://localhost:9200/heartbeat-*/_search?size=0&pretty" \
  -H "Content-Type: application/json" \
  -d '{"aggs": {"monitors": {"terms": {"field": "monitor.name.keyword"}}}}'
```

---

For more information:
- [Official Heartbeat Documentation](https://www.elastic.co/guide/en/beats/heartbeat/current/index.html)
- [Uptime Monitoring Guide](https://www.elastic.co/guide/en/observability/current/uptime-intro.html)
