# Node.js HTTP Server with ELK + APM Integration

A simple Express.js HTTP server that sends logs to Logstash using Winston logger and performance data to Elastic APM Server.

## Features

- Express.js HTTP server
- Winston logger with Logstash transport
- Elastic APM instrumentation for performance monitoring
- Multiple endpoints for testing various APM features
- Automatic request logging and tracing
- Error handling, logging, and APM error capture
- Custom spans for performance analysis
- Distributed tracing support

## Endpoints

- `GET /` - Home endpoint with API documentation
- `GET /health` - Health check endpoint
- `GET /users` - Returns a list of sample users
- `GET /user/:id` - Get single user (demonstrates APM custom spans)
- `GET /slow` - Simulates slow request (demonstrates APM performance monitoring)
- `POST /log` - Custom logging endpoint
- `GET /error` - Simulates an error for logging
- `GET /apm-error` - Simulates an error with APM capture and custom context

## Running Locally

1. Install dependencies:
   ```bash
   npm install
   ```

2. Make sure Logstash is running and accessible at `localhost:5000`

3. Start the server:
   ```bash
   npm start
   ```

   Or for development with auto-reload:
   ```bash
   npm run dev
   ```

4. The server will start on port 3000

## Environment Variables

### Application
- `PORT` - Server port (default: 3000)
- `NODE_ENV` - Environment (development/production)

### Logstash
- `LOGSTASH_HOST` - Logstash hostname (default: logstash)
- `LOGSTASH_PORT` - Logstash TCP port (default: 5000)

### Elastic APM
- `ELASTIC_APM_SERVER_URL` - APM Server URL (default: http://apm-server:8200)
- `ELASTIC_APM_SERVICE_NAME` - Service name in APM (default: node-http-server)
- `ELASTIC_APM_ENVIRONMENT` - Environment label (default: development)
- `ELASTIC_APM_LOG_LEVEL` - APM agent log level (default: info)

## Testing the Integration

### 1. Access the API
```bash
curl http://localhost:3000
```

### 2. Test different endpoints
```bash
# Health check
curl http://localhost:3000/health

# Get users
curl http://localhost:3000/users

# Trigger an error
curl http://localhost:3000/error
```

### 3. Send custom logs
```bash
# Info log
curl -X POST http://localhost:3000/log \
  -H "Content-Type: application/json" \
  -d '{"level": "info", "message": "Custom info message", "data": {"key": "value"}}'

# Error log
curl -X POST http://localhost:3000/log \
  -H "Content-Type: application/json" \
  -d '{"level": "error", "message": "Something went wrong", "data": {"code": 500}}'
```

### 4. View data in Kibana

#### Logs
1. Open Kibana at http://localhost:5601
2. Go to "Management" → "Stack Management" → "Data Views"
3. Create a data view for `logstash-*`
4. Go to "Discover" to view your logs
5. Filter by `service: "node-http-server"` to see only Node.js logs

#### APM
1. In Kibana, go to "Observability" → "APM"
2. Select the "node-http-server" service
3. Explore:
   - **Transactions**: See request performance and latency
   - **Errors**: View captured errors with full context
   - **Metrics**: Monitor system and application metrics
   - **Service Map**: Visualize service dependencies

## Docker

The application is configured to run in Docker as part of the ELK stack. Use the main docker-compose.yml to start all services together.
