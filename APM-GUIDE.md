# Elastic APM (Application Performance Monitoring) Guide

## What is Elastic APM?

Elastic APM is a performance monitoring solution that provides:

- **Performance Monitoring**: Track response times, throughput, and identify bottlenecks
- **Distributed Tracing**: Follow requests across services and see the complete flow
- **Error Tracking**: Capture and analyze errors with full stack traces and context
- **Metrics Collection**: Monitor CPU, memory, and custom application metrics
- **Service Maps**: Visualize dependencies between services

## Architecture

```
┌─────────────┐
│  Node.js    │
│  +APM Agent │──────┐
└─────────────┘      │
                     │  APM Data (traces, metrics, errors)
                     ▼
              ┌─────────────┐
              │ APM Server  │
              └─────────────┘
                     │
                     │  Indexed Data
                     ▼
              ┌──────────────┐
              │Elasticsearch │
              └──────────────┘
                     │
                     │  Visualization
                     ▼
              ┌─────────────┐
              │   Kibana    │
              │  APM UI     │
              └─────────────┘
```

## APM Concepts

### 1. Transactions

Transactions represent a single unit of work, like an HTTP request or a background job.

**Example**: Each HTTP request to your Node.js server is a transaction.

In Kibana APM, you can see:
- Average duration
- Requests per minute (throughput)
- Error rate
- Latency distribution

### 2. Spans

Spans are the building blocks of transactions. They represent operations within a transaction, like database queries or external API calls.

**Example in our app**: The `/user/:id` endpoint creates custom spans:
- `fetch-user-from-db` - Simulates database query
- `enrich-user-data` - Simulates data enrichment

### 3. Errors

APM captures exceptions and errors with full context including:
- Stack traces
- HTTP request details
- Custom metadata
- User information

**Example in our app**: The `/apm-error` endpoint demonstrates error capture with custom context.

### 4. Metrics

APM automatically collects:
- System metrics (CPU, memory)
- JVM/Runtime metrics (for Node.js)
- Custom metrics (you can add your own)

## Using APM in Your Application

### Initial Setup (Already Done)

1. **Install APM Agent**:
   ```json
   {
     "dependencies": {
       "elastic-apm-node": "^4.0.0"
     }
   }
   ```

2. **Initialize APM** (must be first in your code):
   ```javascript
   const apm = require('elastic-apm-node').start({
     serviceName: 'node-http-server',
     serverUrl: 'http://apm-server:8200',
     environment: 'production'
   });
   ```

### Creating Custom Spans

Track specific operations within a transaction:

```javascript
app.get('/example', async (req, res) => {
  // Start a custom span
  const span = apm.startSpan('database-query');
  
  // Your code here
  const result = await database.query('SELECT * FROM users');
  
  // End the span
  if (span) span.end();
  
  res.json(result);
});
```

### Capturing Errors

Manually capture errors with custom context:

```javascript
try {
  // Your code
  throw new Error('Something went wrong');
} catch (error) {
  apm.captureError(error, {
    user: { id: '123', email: 'user@example.com' },
    custom: {
      orderId: 'ABC123',
      severity: 'high'
    }
  });
}
```

### Adding Labels to Transactions

Add metadata to transactions for better filtering:

```javascript
app.get('/checkout', (req, res) => {
  const transaction = apm.currentTransaction;
  if (transaction) {
    transaction.setLabel('userId', req.user.id);
    transaction.setLabel('cartValue', cart.total);
    transaction.setLabel('paymentMethod', 'credit-card');
  }
  // ... handle checkout
});
```

### Custom Transactions

Create transactions for non-HTTP operations:

```javascript
const transaction = apm.startTransaction('process-queue', 'background-job');

try {
  // Process queue items
  await processQueueItems();
  transaction.result = 'success';
} catch (error) {
  transaction.result = 'error';
  apm.captureError(error);
} finally {
  transaction.end();
}
```

## Viewing APM Data in Kibana

### 1. Access APM

1. Open Kibana: http://localhost:5601
2. Click on **Observability** in the left menu
3. Click **APM**

### 2. Service Overview

- **Transactions**: See all endpoints with their performance metrics
- **Throughput**: Requests per minute
- **Latency**: Response time percentiles (p50, p95, p99)
- **Error rate**: Percentage of failed requests

### 3. Analyzing Transactions

Click on any transaction to see:
- **Timeline**: Visualize spans within the transaction
- **Metadata**: Request/response details
- **Trace Sample**: Actual example requests

### 4. Investigating Errors

Go to the **Errors** tab to see:
- Error messages and types
- Stack traces
- Affected requests
- Custom context

### 5. Creating Alerts

Set up alerts for:
- High error rates
- Slow response times
- Throughput anomalies

## Testing APM Features

Run the test script to generate APM data:

```bash
./test-apm-integration.sh
```

This will:
1. Make requests to various endpoints
2. Generate transactions with different durations
3. Create custom spans
4. Trigger errors for APM to capture
5. Send logs to Logstash

## APM Best Practices

### 1. Service Naming

Use consistent, descriptive service names:
- `user-service`
- `payment-api`
- `order-processor`

### 2. Environment Tags

Always set the environment:
- `development`
- `staging`
- `production`

### 3. Custom Spans

Create spans for:
- Database queries
- External API calls
- Complex computations
- Cache operations

### 4. Error Context

Always include relevant context when capturing errors:
- User ID
- Request ID
- Business context (order ID, transaction ID)

### 5. Labels

Use labels for filtering and grouping:
- Customer tier (free, premium, enterprise)
- Feature flags
- A/B test variants
- Geographic region

### 6. Sampling

For high-traffic applications, use sampling:

```javascript
const apm = require('elastic-apm-node').start({
  transactionSampleRate: 0.1 // Sample 10% of transactions
});
```

## Troubleshooting

### APM Data Not Appearing

1. Check APM Server is running:
   ```bash
   docker-compose ps apm-server
   ```

2. Check APM Server logs:
   ```bash
   docker-compose logs apm-server
   ```

3. Verify APM agent is initialized correctly (must be first require)

4. Check environment variables:
   ```bash
   echo $ELASTIC_APM_SERVER_URL
   ```

### High Memory Usage

Adjust APM configuration:

```javascript
{
  maxQueueSize: 512,  // Reduce queue size
  apiRequestTime: 10,  // Send data more frequently
  transactionSampleRate: 0.5  // Sample fewer transactions
}
```

## Advanced Features

### Distributed Tracing

APM automatically propagates trace context across HTTP calls, allowing you to see the complete flow of a request across multiple services.

### Custom Metrics

You can report custom metrics:

```javascript
apm.setCustomContext({
  customMetrics: {
    activeUsers: getActiveUserCount(),
    queueLength: getQueueLength()
  }
});
```

### User Context

Associate transactions with users:

```javascript
apm.setUserContext({
  id: user.id,
  username: user.username,
  email: user.email
});
```

## Resources

- [Elastic APM Node.js Documentation](https://www.elastic.co/guide/en/apm/agent/nodejs/current/index.html)
- [APM Server Reference](https://www.elastic.co/guide/en/apm/server/current/index.html)
- [Kibana APM UI](https://www.elastic.co/guide/en/kibana/current/apm-ui.html)
