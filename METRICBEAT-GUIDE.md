# Metricbeat - Docker Monitoring Guide

## Overview

Metricbeat is configured to collect metrics from:
- **Docker containers** - All running containers in the ELK stack
- **System resources** - CPU, memory, network, disk on the host

## What Metrics Are Collected

### Docker Metrics
- **Container stats**: CPU usage, memory usage, network I/O, disk I/O
- **Container health**: Health check status
- **Docker info**: Docker daemon information
- **Container metadata**: Labels, names, images

### System Metrics
- **CPU**: Usage percentages, load averages
- **Memory**: Total, used, free, swap
- **Network**: Bytes in/out, packets, errors
- **Filesystem**: Disk usage, inodes
- **Processes**: Running processes, CPU/memory per process

## Viewing Metrics in Kibana

### Pre-built Dashboards

1. Login to Kibana at http://localhost:5601 (elastic/admin123)
2. Go to **Analytics** → **Dashboard**
3. Search for these dashboards:
   - **[Metricbeat Docker] Overview**
   - **[Metricbeat System] Host overview**
   - **[Metricbeat System] Overview ECS**

### Infrastructure View

1. Go to **Observability** → **Infrastructure**
2. See all containers and hosts in real-time
3. Click on any container to see detailed metrics

### Create Custom Visualizations

1. Go to **Analytics** → **Discover**
2. Create a data view for `metricbeat-*`
3. Explore fields like:
   - `container.name`
   - `docker.cpu.total.pct`
   - `docker.memory.usage.pct`
   - `system.cpu.total.norm.pct`
   - `system.memory.used.pct`

## Configuration

### Monitored Containers

Metricbeat automatically monitors all containers on the Docker host, including:
- elasticsearch
- kibana
- logstash
- apm-server
- node-app
- metricbeat (itself)

### Collection Interval

Metrics are collected every 10 seconds by default. To change:

Edit `metricbeat/metricbeat.yml`:
```yaml
metricset.period: 30s  # Change to 30 seconds
```

### Add Custom Modules

Edit `metricbeat/metricbeat.yml` and add modules like:

```yaml
- module: nginx
  metricsets: ["stubstatus"]
  enabled: true
  period: 10s
  hosts: ["http://nginx:80"]

- module: redis
  metricsets: ["info", "keyspace"]
  enabled: true
  period: 10s
  hosts: ["redis:6379"]
```

## Useful Queries

### High CPU Containers

In Discover, use query:
```
docker.cpu.total.pct > 0.5
```

### High Memory Usage

```
docker.memory.usage.pct > 0.8
```

### Container Network Traffic

```
container.name: "elasticsearch" AND docker.network.interface: "eth0"
```

## Alerting

Create alerts for container issues:

1. Go to **Stack Management** → **Rules and Connectors**
2. Click **Create rule**
3. Select **Inventory** rule type
4. Configure thresholds:
   - CPU > 80%
   - Memory > 90%
   - Disk > 85%

## Troubleshooting

### No metrics appearing

1. Check Metricbeat is running:
   ```bash
   docker-compose ps metricbeat
   ```

2. Check logs:
   ```bash
   docker-compose logs metricbeat
   ```

3. Verify Docker socket access:
   ```bash
   docker exec metricbeat ls -la /var/run/docker.sock
   ```

### Permission issues

Metricbeat needs access to:
- Docker socket: `/var/run/docker.sock`
- Host filesystem: `/proc`, `/sys/fs/cgroup`

Ensure the container runs as `root` user.

### Dashboards not loading

Run setup to install dashboards:
```bash
docker-compose exec metricbeat metricbeat setup --dashboards
```

## Performance Impact

Metricbeat is lightweight:
- **CPU**: < 1% typically
- **Memory**: ~50-100MB
- **Disk I/O**: Minimal
- **Network**: Small data volume to Elasticsearch

Collection interval of 10s provides good balance between data granularity and system impact.

## Best Practices

1. **Monitor the metrics**: Regularly check container resource usage
2. **Set up alerts**: Get notified of resource issues before they cause problems
3. **Adjust retention**: Configure ILM to manage metricbeat index size
4. **Use filters**: Focus on specific containers or metrics
5. **Correlate with logs**: Use time range selector to correlate metrics with log events

## Advanced Configuration

### Filter specific containers

Add to `metricbeat.yml`:
```yaml
processors:
  - drop_event:
      when:
        not:
          contains:
            container.name: "node-app"
```

### Add custom fields

```yaml
processors:
  - add_fields:
      target: ''
      fields:
        environment: production
        datacenter: us-east-1
```

### Enable autodiscover

Already enabled - Metricbeat automatically discovers new containers!

```yaml
metricbeat.autodiscover:
  providers:
    - type: docker
      hints.enabled: true
```

## Resources

- [Metricbeat Documentation](https://www.elastic.co/guide/en/beats/metricbeat/current/index.html)
- [Docker Module](https://www.elastic.co/guide/en/beats/metricbeat/current/metricbeat-module-docker.html)
- [System Module](https://www.elastic.co/guide/en/beats/metricbeat/current/metricbeat-module-system.html)
