# Elastic APM Configuration

# Service name (used to group related services)
serviceName=node-http-server

# APM Server URL
serverUrl=http://apm-server:8200

# Environment (development, staging, production)
environment=development

# Log level (trace, debug, info, warn, error, fatal)
logLevel=info

# Capture request/response bodies
captureBody=all

# Capture request/response headers
captureHeaders=true

# Transaction sample rate (0.0 - 1.0)
transactionSampleRate=1.0

# Enable capturing of errors
captureErrorLogStackTraces=always

# Maximum queue size
maxQueueSize=1024

# Metrics interval (in seconds)
metricsInterval=30s
