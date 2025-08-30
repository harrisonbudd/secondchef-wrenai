# SecondChef WrenAI Service Communication

This document outlines how WrenAI services communicate with each other and integrate with existing SecondChef infrastructure in Railway.

## Railway Private Network Architecture

### Internal Service Discovery

Railway automatically provides internal networking between services using private domains:

```
http://{service-name}.railway.internal
```

For our WrenAI integration:

```bash
# WrenAI Services
http://qdrant.railway.internal:6333
http://wren-engine.railway.internal:8080  
http://wren-ai-service.railway.internal:5555
http://ibis-server.railway.internal:8000
http://wren-ui.railway.internal:3000

# Existing SecondChef Services
http://secondchef-staging.railway.internal
http://redis-deliversect-webh.railway.internal:6379
http://postgres-deliverect.railway.internal:5432
```

## Service Communication Flow

### 1. Data Flow Architecture

```
SecondChef Database (Postgres)
         ↓ (reads data)
    Wren Engine ← → Ibis Server
         ↓ (processes queries)
    Wren AI Service ← → Qdrant (vector search)
         ↓ (generates responses)
    Wren UI (user interface)
         ↑
    Business Users
```

### 2. Detailed Service Communication

#### Wren UI → All Services
- **To Wren Engine**: SQL query execution, schema introspection
- **To Wren AI Service**: Natural language processing, question answering
- **To Ibis Server**: Data transformation and analysis
- **To Postgres**: Database migrations, metadata storage

#### Wren AI Service → Dependencies
- **To Qdrant**: Vector storage and semantic search
- **To Wren Engine**: SQL validation and execution
- **To OpenAI**: LLM API calls for GPT-5

#### Wren Engine → Dependencies  
- **To Postgres**: Direct database queries and analysis
- **To Ibis Server**: Complex analytical transformations

## Environment Variable Configuration

### Service Endpoint Resolution

Railway automatically resolves these variables:

```bash
# WrenAI Internal Communication
WREN_ENGINE_ENDPOINT=http://${{wren-engine.RAILWAY_PRIVATE_DOMAIN}}:8080
WREN_AI_ENDPOINT=http://${{wren-ai-service.RAILWAY_PRIVATE_DOMAIN}}:5555
IBIS_SERVER_ENDPOINT=http://${{ibis-server.RAILWAY_PRIVATE_DOMAIN}}:8000
QDRANT_HOST=${{qdrant.RAILWAY_PRIVATE_DOMAIN}}

# Existing SecondChef Services
DATABASE_URL=${{Postgres.DATABASE_URL}}
REDIS_URL=${{Redis-Deliversect-Webh.RAILWAY_PRIVATE_DOMAIN}}:6379
```

### Service-Specific Configuration

#### Qdrant (Vector Database)
```bash
# Internal communication
QDRANT__SERVICE__HTTP_PORT=6333
QDRANT__SERVICE__GRPC_PORT=6334

# Accessed by: wren-ai-service
```

#### Wren Engine (Query Processor)
```bash
# Internal endpoints
WREN_ENGINE_PORT=8080
WREN_ENGINE_SQL_PORT=7432

# Database connection (shared with SecondChef)
DATABASE_URL=${{Postgres.DATABASE_URL}}

# Accessed by: wren-ui, wren-ai-service, ibis-server
```

#### Wren AI Service (LLM Integration)
```bash
# Service configuration
WREN_AI_SERVICE_PORT=5555
CONFIG_PATH=/app/config.yaml

# Dependencies
QDRANT_HOST=${{qdrant.RAILWAY_PRIVATE_DOMAIN}}
WREN_ENGINE_ENDPOINT=http://${{wren-engine.RAILWAY_PRIVATE_DOMAIN}}:8080

# External API
OPENAI_API_KEY=your_key_here
GENERATION_MODEL=gpt-5-2025-08-07

# Accessed by: wren-ui
```

#### Ibis Server (Data Transformation)
```bash
# Service configuration
IBIS_SERVER_PORT=8000

# Dependencies
WREN_ENGINE_ENDPOINT=http://${{wren-engine.RAILWAY_PRIVATE_DOMAIN}}:8080

# Accessed by: wren-ui, wren-ai-service
```

#### Wren UI (Frontend)
```bash
# Service configuration
WREN_UI_PORT=3000
DB_TYPE=postgresql

# Database (shared with SecondChef)
DATABASE_URL=${{Postgres.DATABASE_URL}}

# WrenAI service dependencies
WREN_ENGINE_ENDPOINT=http://${{wren-engine.RAILWAY_PRIVATE_DOMAIN}}:8080
WREN_AI_ENDPOINT=http://${{wren-ai-service.RAILWAY_PRIVATE_DOMAIN}}:5555
IBIS_SERVER_ENDPOINT=http://${{ibis-server.RAILWAY_PRIVATE_DOMAIN}}:8000

# Public access via Railway domain
```

## Network Security

### Railway Private Network Benefits
- **Isolated Communication**: Services communicate via private network
- **No External Exposure**: Internal services not exposed to internet
- **Automatic SSL**: Railway handles SSL termination
- **Service Discovery**: Automatic DNS resolution for services

### Access Control
- **Database Permissions**: WrenAI user has read-only access to SecondChef data
- **Schema Separation**: WrenAI metadata stored in separate schema
- **API Authentication**: OpenAI API key secured in environment variables

## Health Checks and Monitoring

### Service Health Endpoints

```bash
# Health check URLs (internal network)
GET http://qdrant.railway.internal:6333/health
GET http://wren-engine.railway.internal:8080/v1/health  
GET http://wren-ai-service.railway.internal:5555/health
GET http://ibis-server.railway.internal:8000/health
GET http://wren-ui.railway.internal:3000/api/health
```

### Service Dependencies

Railway deployment order for proper startup:

1. **Qdrant** (no dependencies)
2. **Wren Engine** (depends on Postgres)
3. **Ibis Server** (depends on Wren Engine)
4. **Wren AI Service** (depends on Qdrant, Wren Engine)
5. **Wren UI** (depends on all other services)

## Integration with Existing SecondChef Services

### Database Sharing Strategy

```sql
-- SecondChef data (existing)
public.customers
public.orders  
public.menu_items
public.order_items
public.restaurants

-- WrenAI metadata (new)
wrenai.project
wrenai.model
wrenai.model_column
wrenai.relation
wrenai.thread (AI conversations)
```

### Cross-Service Integration Possibilities

#### Option 1: API Integration
SecondChef app can call WrenAI APIs directly:

```javascript
// From SecondChef frontend/backend
const wrenaiResponse = await fetch('http://wren-ui.railway.internal:3000/api/ask', {
  method: 'POST',
  body: JSON.stringify({ question: 'What are our top selling items?' })
});
```

#### Option 2: Embedded Analytics
Embed WrenAI insights directly in SecondChef dashboard:

```html
<!-- In SecondChef dashboard -->
<iframe src="https://wren-ui-xxx.railway.app/dashboard/analytics"></iframe>
```

#### Option 3: Webhook Integration  
WrenAI can notify SecondChef of important insights:

```bash
# WrenAI sends insights to SecondChef
POST http://secondchef-staging.railway.internal/api/analytics/insights
```

## Troubleshooting Communication Issues

### Common Issues and Solutions

#### 1. Service Not Reachable
```bash
# Check if service is running
railway logs -s wren-engine

# Verify environment variables
railway env -s wren-ui | grep WREN_ENGINE_ENDPOINT
```

#### 2. Database Connection Issues
```bash
# Test database connectivity
railway connect postgres
\dt wrenai.*

# Verify permissions
SELECT has_schema_privilege('wrenai_user', 'public', 'USAGE');
```

#### 3. Vector Database Connection
```bash
# Test Qdrant connectivity
curl http://qdrant.railway.internal:6333/health

# Check collections
curl http://qdrant.railway.internal:6333/collections
```

### Service Communication Testing

```bash
# Test service mesh connectivity
railway run --service wren-ui -- curl http://wren-engine.railway.internal:8080/v1/health
railway run --service wren-ai-service -- curl http://qdrant.railway.internal:6333/health
```

## Performance Considerations

### Network Latency
- **Internal Network**: <5ms latency between Railway services
- **External APIs**: OpenAI API calls ~100-500ms
- **Database Queries**: Optimized with proper indexing

### Connection Pooling
- **PostgreSQL**: Shared connection pool with SecondChef
- **Redis**: Optional caching layer for query results
- **Qdrant**: Persistent connections for vector operations

### Scaling Considerations
- **Horizontal Scaling**: Each service can scale independently
- **Database Load**: Monitor query impact on SecondChef operations
- **Resource Isolation**: Services have dedicated compute resources