# ELK Stack + APM with Docker Compose

This setup includes Elasticsearch, Logstash, Kibana (ELK Stack), and Elastic APM Server running in Docker containers, with a Node.js HTTP server integrated for demonstration.

## Services

- **Elasticsearch**: Search and analytics engine (ports 9200, 9300)
- **Logstash**: Data processing pipeline (ports 5044, 5000, 9600)
- **Kibana**: Visualization and management interface (port 5601)
- **APM Server**: Application Performance Monitoring server (port 8200)
- **Metricbeat**: Metrics collector for Docker containers and system metrics
- **Heartbeat**: Uptime and availability monitoring for all services
- **Node.js App**: Express HTTP server with Winston logging and APM instrumentation (port 3000)

## Prerequisites

- Docker
- Docker Compose
- At least 4GB of RAM available for Docker

## Security

🔒 **Security is ENABLED** with the following default credentials:

- **Elasticsearch/Kibana Login**: `elastic` / `admin123`
- **APM Secret Token**: `apm_secret_token_change_me`

⚠️ **IMPORTANT**: Change these passwords before production use!

See [SECURITY.md](SECURITY.md) for detailed security configuration and best practices.

## Quick Start

1. Start the ELK stack:
   ```bash
   docker-compose up -d
   ```

2. Wait for services to initialize (30-60 seconds)

3. Check the status:
   ```bash
   docker-compose ps
   ```

4. Access Kibana:
   - Open: http://localhost:5601
   - Login: `elastic` / `admin123`

5. View logs:
   ```bash
   docker-compose logs -f
   ```

6. Test Elasticsearch:
   ```bash
   curl -u elastic:admin123 http://localhost:9200
   ```

7. Test the Node.js application:
   ```bash
   curl http://localhost:3000
   ```

8. Access APM in Kibana:
   - Login to Kibana
   - Go to **Observability** → **APM**
   - Select **node-http-server** service

## Node.js Application Integration

The included Node.js HTTP server demonstrates real-world ELK + APM integration:

- **Logging**: All logs sent to Logstash using Winston
- **APM**: Performance monitoring, distributed tracing, and error tracking
- **Metrics**: Automatic collection of request/response metrics

### Testing the Node.js App

```bash
# Run comprehensive APM tests
./test-apm-integration.sh

# Check Metricbeat metrics collection
./test-metricbeat.sh

# Check Heartbeat uptime monitoring
./test-heartbeat.sh

# Or test manually:

# Home endpoint
curl http://localhost:3000

# Health check
curl http://localhost:3000/health

# Get sample users
curl http://localhost:3000/users

# Test APM custom spans
curl http://localhost:3000/user/1

# Test slow endpoint (APM performance monitoring)
curl http://localhost:3000/slow

# Trigger APM error tracking
curl http://localhost:3000/apm-error

# Send custom logs
curl -X POST http://localhost:3000/log \
  -H "Content-Type: application/json" \
  -d '{"level": "info", "message": "Test message", "data": {"userId": 123}}'
```

### Viewing Data in Kibana

#### Logs (via Logstash)

1. Open Kibana at http://localhost:5601
2. Navigate to **Management** → **Stack Management** → **Data Views**
3. Create a data view with pattern `logstash-*`
4. Go to **Discover** to view all logs
5. Filter by `service: "node-http-server"` to see Node.js application logs

#### APM (Application Performance Monitoring)

1. In Kibana, go to **Observability** → **APM**
2. Select the **node-http-server** service
3. View:
   - **Transactions**: Request performance, latency distribution, throughput
   - **Errors**: Captured errors with stack traces and context
   - **Metrics**: JVM metrics, system metrics, custom metrics
   - **Service Map**: Visual representation of service dependencies
   - **Traces**: Distributed traces showing request flow and spans

#### Key APM Features Demonstrated

- **Custom Spans**: `/user/:id` endpoint shows custom span creation for simulated DB queries
- **Performance Monitoring**: `/slow` endpoint demonstrates slow transaction tracking
- **Error Tracking**: `/apm-error` endpoint shows error capture with custom context
- **Automatic Instrumentation**: All Express routes automatically tracked

All HTTP requests, errors, and custom logs are automatically sent to both Logstash (for logs) and APM Server (for performance data).

#### Metrics (via Metricbeat)

1. In Kibana, go to **Analytics** → **Dashboard**
2. Search for "Docker" in the dashboard list
3. View pre-built dashboards:
   - **[Metricbeat Docker] Overview** - Container metrics overview
   - **[Metricbeat System] Host Overview** - System-level metrics
4. Or go to **Observability** → **Infrastructure** to see all containers
5. Available metrics include:
   - **Container metrics**: CPU, memory, disk I/O, network
   - **System metrics**: Host CPU, memory, load, filesystem
   - **Docker daemon**: Container health, events, stats

Metricbeat automatically collects metrics from all Docker containers every 10 seconds.

#### Uptime (via Heartbeat)

1. In Kibana, go to **Observability** → **Uptime**
2. View monitor status for all services:
   - **Elasticsearch** - HTTP health check
   - **Kibana** - HTTP API status check
   - **APM Server** - HTTP availability check
   - **Node.js App** - HTTP health endpoint check
   - **Logstash** - TCP port connectivity check
3. Each monitor shows:
   - **Current status**: Up or Down
   - **Response time**: Latency in milliseconds
   - **Availability**: Uptime percentage
   - **Historical data**: Trends and patterns
4. Or go to **Analytics** → **Dashboard** and search for "Heartbeat"

Heartbeat checks all services every 10 seconds and provides uptime monitoring.

See [HEARTBEAT-GUIDE.md](HEARTBEAT-GUIDE.md) for detailed uptime monitoring documentation.

## Sending Data to Logstash

You can send data to Logstash via TCP on port 5000:

```bash
echo '{"message": "Hello ELK", "timestamp": "2024-01-01T00:00:00"}' | nc localhost 5000
```

Metricbeat sends metrics to Elasticsearch on port 5044.

## Stopping the Stack

```bash
docker-compose down
```

To remove volumes as well:
```bash
docker-compose down -v
```

## Configuration

- **Logstash Pipeline**: `logstash/pipeline/logstash.conf`
- **Logstash Config**: `logstash/config/logstash.yml`
- **Metricbeat Config**: `metricbeat/metricbeat.yml`
- **Heartbeat Config**: `heartbeat/heartbeat.yml`
- **Docker Compose**: `docker-compose.yml`
- **Node.js App**: `node-app/` (see [node-app/README.md](node-app/README.md) for details)

## Complete Observability Stack

This setup provides full-stack observability with three pillars:

### 📝 Logs (Logstash)
- **Purpose**: Centralized logging from all applications
- **Data Source**: Application logs via Winston + Logstash transport
- **View In**: Kibana → Analytics → Discover (logstash-* index)
- **Features**: Structured logging, log correlation with APM traces
- **Guide**: Built into this README

### 🔍 APM (Application Performance Monitoring)
- **Purpose**: Distributed tracing and performance monitoring
- **Data Source**: Elastic APM agent in Node.js application
- **View In**: Kibana → Observability → APM
- **Features**: Transaction traces, error tracking, custom spans, service maps
- **Guide**: See [APM-GUIDE.md](APM-GUIDE.md)

### 📊 Metrics (Metricbeat)
- **Purpose**: Infrastructure and container monitoring
- **Data Source**: Docker daemon, system metrics
- **View In**: Kibana → Analytics → Dashboard (search "Docker") or Observability → Infrastructure
- **Features**: CPU, memory, network, disk I/O, container health
- **Guide**: See [METRICBEAT-GUIDE.md](METRICBEAT-GUIDE.md)

### 💓 Uptime (Heartbeat)
- **Purpose**: Service availability and response time monitoring
- **Data Source**: HTTP/TCP health checks every 10 seconds
- **View In**: Kibana → Observability → Uptime
- **Features**: Uptime percentage, response times, downtime alerts
- **Guide**: See [HEARTBEAT-GUIDE.md](HEARTBEAT-GUIDE.md)

**Together**, these provide complete visibility into:
- What happened? (Logs)
- Why is it slow? (APM)
- How are resources? (Metrics)
- Is it up? (Uptime)

## Customization

### Modify Logstash Pipeline

Edit `logstash/pipeline/logstash.conf` to customize input, filter, and output configurations.

### Adjust Memory Settings

In `docker-compose.yml`, modify:
- `ES_JAVA_OPTS` for Elasticsearch
- `LS_JAVA_OPTS` for Logstash

### Enable Security

To enable X-Pack security, modify the Elasticsearch environment variables and update Kibana/Logstash configurations accordingly.

## Troubleshooting

### Elasticsearch fails to start

- Increase Docker memory limit to at least 4GB
- Check vm.max_map_count: `sysctl vm.max_map_count`
- If needed, increase it: `sudo sysctl -w vm.max_map_count=262144`

### Port conflicts

If ports are already in use, modify the port mappings in `docker-compose.yml`.
