#!/bin/bash

# Install curl if not available
if ! command -v curl &> /dev/null; then
    echo "Installing curl..."
    apt-get update -qq && apt-get install -y -qq curl > /dev/null 2>&1
fi

# Wait for Elasticsearch and Kibana to be ready
echo "Waiting for Elasticsearch..."
until curl -s -u elastic:admin123 http://elasticsearch:9200/_cluster/health | grep -q '"status":"green\|yellow"'; do
    sleep 5
done

echo "Waiting for Kibana..."
until curl -s -I http://kibana:5601/api/status | grep -q 'HTTP/1.1 200 OK'; do
    sleep 5
done

echo "Elasticsearch and Kibana are ready!"

# Run APM Server setup to install templates
echo "Setting up APM Server templates..."
apm-server setup --index-management \
  -E output.elasticsearch.hosts=["elasticsearch:9200"] \
  -E output.elasticsearch.username=elastic \
  -E output.elasticsearch.password=admin123 \
  -E apm-server.kibana.host=kibana:5601 \
  -E apm-server.kibana.username=elastic \
  -E apm-server.kibana.password=admin123

# Start APM Server
echo "Starting APM Server..."
exec apm-server -e
