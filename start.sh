#!/bin/bash

echo "🚀 Starting ELK Stack + APM with Node.js Integration..."
echo ""

# Check if docker-compose is available
if ! command -v docker-compose &> /dev/null; then
    echo "❌ docker-compose is not installed. Please install it first."
    exit 1
fi

# Start the stack
echo "📦 Starting all services..."
docker-compose up -d

# Wait for services to be healthy
echo ""
echo "⏳ Waiting for services to be ready..."
sleep 10

# Check service status
echo ""
echo "📊 Service Status:"
docker-compose ps

echo ""
echo "✅ ELK Stack + APM is starting up!"
echo ""
echo "� Security Enabled - Default Credentials:"
echo "   Username: elastic"
echo "   Password: admin123"
echo ""
echo "⚠️  CHANGE THESE PASSWORDS IN PRODUCTION!"
echo ""
echo "🔗 Access Points:"
echo "   Elasticsearch: http://localhost:9200 (login: elastic/admin123)"
echo "   Kibana:        http://localhost:5601 (login: elastic/admin123)"
echo "   APM Server:    http://localhost:8200"
echo "   Node.js App:   http://localhost:3000"
echo ""
echo "📊 Data Collection:"
echo "   Logs:     Logstash (all application logs)"
echo "   APM:      Application performance & traces"
echo "   Metrics:  Metricbeat (Docker containers & system)"
echo "   Uptime:   Heartbeat (service availability & response times)"
echo """
echo "💡 Quick Test Commands:"
echo "   # Test Node.js app"
echo "   curl http://localhost:3000"
echo ""
echo "   # Run all test scripts"
echo "   ./test-apm-integration.sh     # Test APM tracing"
echo "   ./test-metricbeat.sh          # Test metrics collection"
echo "   ./test-heartbeat.sh           # Test uptime monitoring"
echo ""
echo "   # View logs"
echo "   docker-compose logs -f node-app"
echo ""
echo "📝 Next Steps:"
echo "   1. Wait 30-60 seconds for all services to fully start"
echo "   2. Open Kibana at http://localhost:5601"
echo "   3. Login with: elastic / admin123"
echo "   4. Go to 'Observability' → 'APM' to see performance data"
echo "   5. Go to 'Observability' → 'Uptime' to see service availability"
echo "   6. Go to 'Analytics' → 'Dashboard' and search 'Docker' for metrics"
echo "   7. Create a data view for 'logstash-*' to see logs"
echo "   8. Run test scripts to verify all integrations"
echo ""
echo "📚 Documentation:"
echo "   Security:    See SECURITY.md"
echo "   APM:         See APM-GUIDE.md"
echo "   Metricbeat:  See METRICBEAT-GUIDE.md"
echo "   Heartbeat:   See HEARTBEAT-GUIDE.md"
echo """
