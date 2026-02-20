// APM must be initialized FIRST, before any other requires
const apm = require('elastic-apm-node').start({
  serviceName: process.env.ELASTIC_APM_SERVICE_NAME || 'node-http-server',
  serverUrl: process.env.ELASTIC_APM_SERVER_URL || 'http://apm-server:8200',
  secretToken: process.env.ELASTIC_APM_SECRET_TOKEN || '',
  environment: process.env.ELASTIC_APM_ENVIRONMENT || 'development',
  logLevel: process.env.ELASTIC_APM_LOG_LEVEL || 'info',
  captureBody: 'all',
  captureHeaders: true
});

const express = require('express');
const winston = require('winston');
const LogstashTransport = require('winston-logstash/lib/winston-logstash-latest');

const app = express();
const PORT = process.env.PORT || 3000;
const LOGSTASH_HOST = process.env.LOGSTASH_HOST || 'logstash';
const LOGSTASH_PORT = process.env.LOGSTASH_PORT || 5000;

// ECS-compliant Winston format for APM correlation
const ecsFormat = winston.format.combine(
  winston.format.timestamp(),
  winston.format((info) => {
    // Rename timestamp to @timestamp for ECS compliance
    info['@timestamp'] = info.timestamp;
    delete info.timestamp;
    return info;
  })()
);

// Configure Winston logger with Logstash transport
const logger = winston.createLogger({
  level: 'info',
  format: ecsFormat,
  defaultMeta: { 
    'service.name': 'node-http-server',
    environment: process.env.NODE_ENV || 'development'
  },
  transports: [
    // Console transport for local debugging
    new winston.transports.Console({
      format: winston.format.combine(
        winston.format.colorize(),
        winston.format.timestamp(),
        winston.format.printf(({ timestamp, level, message, ...meta }) => {
          return `${timestamp} [${level}]: ${message} ${Object.keys(meta).length ? JSON.stringify(meta) : ''}`;
        })
      )
    }),
    // Logstash transport
    new LogstashTransport({
      port: LOGSTASH_PORT,
      host: LOGSTASH_HOST,
      max_connect_retries: -1,
      timeout_connect_retries: 5000
    })
  ]
});

// Helper function to add APM trace context to logs
function logWithTrace(level, message, meta = {}) {
  const enrichedMeta = { ...meta };
  
  // Get current transaction
  const transaction = apm.currentTransaction;
  
  if (transaction) {
    // Add ECS-compliant trace correlation fields
    enrichedMeta['trace.id'] = transaction.traceId;
    enrichedMeta['transaction.id'] = transaction.id;
    enrichedMeta['service.name'] = 'node-http-server';
  }
  
  // Get current span if available
  const span = apm.currentSpan;
  if (span && span.id) {
    enrichedMeta['span.id'] = span.id;
  }
  
  logger.log(level, message, enrichedMeta);
}

// Middleware to parse JSON
app.use(express.json());

// Middleware to log all requests
app.use((req, res, next) => {
  logWithTrace('info', 'Incoming request', {
    method: req.method,
    path: req.path,
    ip: req.ip,
    userAgent: req.get('user-agent')
  });
  next();
});

// Routes
app.get('/', (req, res) => {
  logWithTrace('info', 'Home endpoint accessed');
  res.json({ 
    message: 'Welcome to Node.js ELK + APM Integration Demo',
    endpoints: [
      'GET /',
      'GET /health',
      'GET /users',
      'GET /user/:id - Test APM spans',
      'GET /slow - Simulate slow request',
      'POST /log',
      'GET /error',
      'GET /apm-error - APM error tracking'
    ]
  });
});

app.get('/health', (req, res) => {
  logWithTrace('info', 'Health check performed');
  res.json({ 
    status: 'healthy',
    timestamp: new Date().toISOString(),
    uptime: process.uptime()
  });
});

app.get('/users', (req, res) => {
  const users = [
    { id: 1, name: 'Alice', email: 'alice@example.com' },
    { id: 2, name: 'Bob', email: 'bob@example.com' },
    { id: 3, name: 'Charlie', email: 'charlie@example.com' }
  ];
  
  logWithTrace('info', 'Users list retrieved', { count: users.length });
  res.json(users);
});

app.post('/log', (req, res) => {
  const { level = 'info', message, data } = req.body;
  
  logWithTrace(level, message || 'Custom log message', data || {});
  
  res.json({ 
    success: true,
    message: 'Log sent to Logstash',
    level,
    timestamp: new Date().toISOString()
  });
});

app.get('/error', (req, res) => {
  logWithTrace('error', 'Error endpoint triggered', {
    code: 'DEMO_ERROR',
    details: 'This is a simulated error for testing'
  });
  
  res.status(500).json({ 
    error: 'This is a simulated error',
    timestamp: new Date().toISOString()
  });
});

// APM-specific endpoints for demonstration

// Demonstrate APM custom spans
app.get('/user/:id', async (req, res) => {
  const userId = req.params.id;
  
  // Create a custom span for database simulation
  const span = apm.startSpan('fetch-user-from-db');
  
  // Simulate database query
  await new Promise(resolve => setTimeout(resolve, 100));
  
  const user = {
    id: userId,
    name: `User ${userId}`,
    email: `user${userId}@example.com`,
    fetchedAt: new Date().toISOString()
  };
  
  if (span) span.end();
  
  // Create another span for enrichment
  const enrichSpan = apm.startSpan('enrich-user-data');
  await new Promise(resolve => setTimeout(resolve, 50));
  user.roles = ['user'];
  if (enrichSpan) enrichSpan.end();
  
  logWithTrace('info', 'User fetched', { userId });
  res.json(user);
});

// Simulate slow endpoint to demonstrate APM performance monitoring
app.get('/slow', async (req, res) => {
  const transaction = apm.currentTransaction;
  if (transaction) {
    transaction.setLabel('endpoint', 'slow');
    transaction.setLabel('delay', '2000ms');
  }
  
  logWithTrace('info', 'Slow endpoint called - simulating delay');
  
  // Simulate slow processing
  const span = apm.startSpan('slow-processing');
  await new Promise(resolve => setTimeout(resolve, 2000));
  if (span) span.end();
  
  res.json({
    message: 'Slow operation completed',
    duration: '2000ms',
    timestamp: new Date().toISOString()
  });
});

// Demonstrate APM error capture
app.get('/apm-error', (req, res) => {
  try {
    // Simulate an error
    const error = new Error('This is a captured APM error');
    error.code = 'APM_TEST_ERROR';
    
    // Capture error in APM
    apm.captureError(error, {
      user: { id: '123', username: 'testuser' },
      custom: {
        endpoint: '/apm-error',
        severity: 'high'
      }
    });
    
    logWithTrace('error', 'APM error captured', { error: error.message });
    
    res.status(500).json({
      error: 'Error captured by APM',
      message: error.message,
      timestamp: new Date().toISOString()
    });
  } catch (err) {
    apm.captureError(err);
    res.status(500).json({ error: 'Unexpected error' });
  }
});

// 404 handler
app.use((req, res) => {
  logWithTrace('warn', 'Route not found', {
    method: req.method,
    path: req.path
  });
  
  res.status(404).json({ 
    error: 'Not found',
    path: req.path
  });
});

// Error handler
app.use((err, req, res, next) => {
  // Capture error in APM
  apm.captureError(err);
  
  logWithTrace('error', 'Unhandled error', {
    error: err.message,
    stack: err.stack,
    path: req.path
  });
  
  res.status(500).json({ 
    error: 'Internal server error'
  });
});

// Start server
app.listen(PORT, () => {
  logWithTrace('info', `Server started on port ${PORT}`, {
    logstashHost: LOGSTASH_HOST,
    logstashPort: LOGSTASH_PORT,
    apmServerUrl: process.env.ELASTIC_APM_SERVER_URL
  });
});

// Graceful shutdown
process.on('SIGTERM', () => {
  logWithTrace('info', 'SIGTERM received, shutting down gracefully');
  process.exit(0);
});

process.on('SIGINT', () => {
  logWithTrace('info', 'SIGINT received, shutting down gracefully');
  process.exit(0);
});
