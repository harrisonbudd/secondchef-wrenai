# SecondChef WrenAI Deployment Guide

Complete guide for deploying WrenAI as additional services to your existing SecondChef v6 Railway project.

## Prerequisites

✅ **Railway Account**: Access to SecondChef v6 project  
✅ **Railway Pro Plan**: Required for additional services (upgrade from Hobby)  
✅ **OpenAI API Key**: With GPT-5 access  
✅ **GitHub Repository**: This secondchef-wrenai repository  
✅ **Database Access**: Admin access to existing Postgres database  

## Pre-Deployment Checklist

### 1. Railway Plan Upgrade
Your current project likely needs a plan upgrade:

```bash
# Check current plan limits
# Hobby Plan: 5 services max
# Pro Plan: 20 services max

# Current SecondChef services: ~4-5 services
# WrenAI addition: +5 services  
# Total needed: ~9-10 services → Pro Plan required
```

### 2. Database Preparation
Run the database integration script:

```sql
-- Connect to your SecondChef Postgres database
-- Run: /secondchef-wrenai/database-integration.sql
```

### 3. Repository Setup
Push this repository to GitHub and connect to Railway.

## Deployment Steps

### Step 1: Connect Repository to Railway

1. Go to your **SecondChef v6** project in Railway
2. Click **"New Service"**
3. Select **"GitHub Repo"**
4. Connect **`secondchef-wrenai`** repository
5. Railway will detect multiple Dockerfiles - we'll configure each service separately

### Step 2: Deploy Services in Order

**IMPORTANT**: Deploy in this exact order to handle dependencies:

#### Service 1: Qdrant (Vector Database)
```bash
Railway Service Configuration:
- Name: "qdrant"
- Repository: secondchef-wrenai  
- Root Directory: "/"
- Dockerfile Path: "dockerfiles/Dockerfile.qdrant"
```

**Environment Variables:**
```bash
QDRANT__SERVICE__HTTP_PORT=6333
QDRANT__SERVICE__GRPC_PORT=6334
```

**Wait for deployment to complete before proceeding**

#### Service 2: Wren Engine (Query Processor)
```bash
Railway Service Configuration:
- Name: "wren-engine"
- Repository: secondchef-wrenai
- Root Directory: "/"  
- Dockerfile Path: "dockerfiles/Dockerfile.wren-engine"
```

**Environment Variables:**
```bash
WREN_ENGINE_PORT=8080
WREN_ENGINE_SQL_PORT=7432
DATABASE_URL=${{Postgres.DATABASE_URL}}
```

**Wait for deployment to complete before proceeding**

#### Service 3: Ibis Server (Data Transformation)
```bash
Railway Service Configuration:
- Name: "ibis-server"
- Repository: secondchef-wrenai
- Root Directory: "/"
- Dockerfile Path: "dockerfiles/Dockerfile.ibis-server"
```

**Environment Variables:**
```bash
IBIS_SERVER_PORT=8000
WREN_ENGINE_ENDPOINT=http://${{wren-engine.RAILWAY_PRIVATE_DOMAIN}}:8080
```

**Wait for deployment to complete before proceeding**

#### Service 4: Wren AI Service (LLM Processing)
```bash
Railway Service Configuration:
- Name: "wren-ai-service"
- Repository: secondchef-wrenai
- Root Directory: "/"
- Dockerfile Path: "dockerfiles/Dockerfile.wren-ai-service"
```

**Environment Variables:**
```bash
PYTHONUNBUFFERED=1
CONFIG_PATH=/app/config.yaml
WREN_AI_SERVICE_PORT=5555
QDRANT_HOST=${{qdrant.RAILWAY_PRIVATE_DOMAIN}}
SHOULD_FORCE_DEPLOY=1

# REQUIRED: Your OpenAI API Key
OPENAI_API_KEY=your_openai_api_key_here
GENERATION_MODEL=gpt-5-2025-08-07

# Optional: LLM Observability
LANGFUSE_SECRET_KEY=
LANGFUSE_PUBLIC_KEY=
```

**Wait for deployment to complete before proceeding**

#### Service 5: Wren UI (Frontend Interface)
```bash
Railway Service Configuration:
- Name: "wren-ui"
- Repository: secondchef-wrenai
- Root Directory: "/"
- Dockerfile Path: "dockerfiles/Dockerfile.wren-ui"
```

**Environment Variables:**
```bash
# Database Configuration (Shared with SecondChef)
DB_TYPE=postgresql
DATABASE_URL=${{Postgres.DATABASE_URL}}

# Service Endpoints
WREN_ENGINE_ENDPOINT=http://${{wren-engine.RAILWAY_PRIVATE_DOMAIN}}:8080
WREN_AI_ENDPOINT=http://${{wren-ai-service.RAILWAY_PRIVATE_DOMAIN}}:5555
IBIS_SERVER_ENDPOINT=http://${{ibis-server.RAILWAY_PRIVATE_DOMAIN}}:8000

# LLM Configuration
GENERATION_MODEL=gpt-5-2025-08-07

# Product Versions
WREN_PRODUCT_VERSION=0.27.0
WREN_ENGINE_VERSION=0.18.3
WREN_AI_SERVICE_VERSION=0.27.1
WREN_UI_VERSION=0.31.1

# User Configuration (Generate UUID v4)
USER_UUID=12345678-1234-1234-1234-123456789abc

# Telemetry (Disable for private deployment)
TELEMETRY_ENABLED=false
NEXT_PUBLIC_TELEMETRY_ENABLED=false

# Project Context
PROJECT_NAME=SecondChef
INTEGRATION_TYPE=business-intelligence

# Experimental Features
EXPERIMENTAL_ENGINE_RUST_VERSION=false
```

### Step 3: Verify Deployment

#### Health Check All Services
```bash
# Check service health (use Railway dashboard or CLI)
railway logs -s qdrant
railway logs -s wren-engine  
railway logs -s ibis-server
railway logs -s wren-ai-service
railway logs -s wren-ui
```

#### Test Service Communication
```bash
# From Railway CLI
railway run -s wren-ui -- curl http://wren-engine.railway.internal:8080/v1/health
railway run -s wren-ai-service -- curl http://qdrant.railway.internal:6333/health
```

### Step 4: Database Integration Setup

#### Run Migration Scripts
WrenAI UI will automatically create its metadata tables on first startup. Monitor logs:

```bash
railway logs -s wren-ui
# Look for migration success messages
```

#### Verify Database Integration
Connect to your Postgres database and verify:

```sql
-- Check WrenAI schema creation
\dn wrenai

-- Check WrenAI tables
\dt wrenai.*

-- Verify permissions
SELECT has_schema_privilege('wrenai_user', 'wrenai', 'USAGE');
```

## Post-Deployment Configuration

### Step 1: Access WrenAI Interface

1. Go to Railway dashboard → wren-ui service
2. Click on the **public domain** (e.g., `wren-ui-xxx.railway.app`)
3. You should see the WrenAI interface

### Step 2: Connect to SecondChef Database

1. In WrenAI interface, go to **"Data Sources"**
2. Click **"Add Data Source"**
3. Configure PostgreSQL connection:
   ```
   Type: PostgreSQL
   Host: [use existing Postgres connection details]
   Database: [your SecondChef database name]
   Schema: public
   Username: wrenai_user
   Password: [from database setup]
   ```

### Step 3: Model Your SecondChef Data

1. **Import Schema**: WrenAI will discover your tables
2. **Define Relationships**: Map connections between:
   - customers → orders
   - orders → order_items  
   - order_items → menu_items
   - restaurants → menu_items
3. **Add Descriptions**: Enhance tables/columns with business context
4. **Deploy Model**: Activate the data model

### Step 4: Test Natural Language Queries

Try these sample questions:
- "What was our revenue last week?"
- "Show me the most popular menu items"
- "Which customers order most frequently?"
- "What's our average order value by day?"

## Environment Variable Reference

### Complete Environment Setup

Copy and customize from `/secondchef-wrenai/.env.example`:

**Required Variables:**
- `OPENAI_API_KEY`: Your GPT-5 enabled API key
- `USER_UUID`: Generate UUID v4 at uuidgenerator.net
- `DATABASE_URL`: Automatically provided by Railway

**Service Communication:**
- Automatically resolved by Railway using `${{service.RAILWAY_PRIVATE_DOMAIN}}`

**Optional Observability:**
- `LANGFUSE_SECRET_KEY`: For LLM monitoring
- `TELEMETRY_ENABLED`: Set to `false` for privacy

## Monitoring and Troubleshooting

### Service Health Monitoring

```bash
# Check all service statuses
for service in qdrant wren-engine ibis-server wren-ai-service wren-ui; do
  echo "Checking $service..."
  railway run -s $service -- curl -f http://localhost:[PORT]/health
done
```

### Common Issues

#### 1. Service Startup Failures
```bash
# Check logs for specific service
railway logs -s [service-name]

# Common issues:
# - Database connection failures
# - Missing environment variables  
# - Port conflicts
# - Insufficient resources
```

#### 2. Database Connection Issues
```sql
-- Test database connectivity
SELECT current_database(), current_user;

-- Check WrenAI permissions
\dp wrenai.*

-- Verify table access
SELECT count(*) FROM public.orders LIMIT 1;
```

#### 3. AI Service Issues
```bash
# Check OpenAI API key validity
railway run -s wren-ai-service -- python -c "
import openai
openai.api_key = 'your_key'
print(openai.Model.list())
"

# Check vector database connection
railway run -s wren-ai-service -- curl http://qdrant.railway.internal:6333/collections
```

### Performance Optimization

#### 1. Database Query Optimization
- Ensure indexes exist on frequently queried columns
- Monitor query performance in Postgres logs
- Consider read replicas for heavy analytical workloads

#### 2. Resource Allocation
- Monitor CPU/memory usage in Railway dashboard
- Scale services vertically if needed
- Consider horizontal scaling for high-load scenarios

#### 3. Caching Strategy
- Enable query result caching in WrenAI settings
- Use Redis for intermediate result caching
- Implement materialized views for complex analytics

## Cost Management

### Monthly Cost Breakdown
```
Railway Pro Plan Upgrade: ~$20/month
Additional 5 Services: ~$80-120/month  
OpenAI API Usage: $50-200/month (variable)
Total Additional Cost: ~$150-340/month
```

### Cost Optimization Tips
1. **Right-size Services**: Start with minimal resources, scale up as needed
2. **Monitor API Usage**: Track OpenAI token consumption
3. **Use Caching**: Reduce redundant API calls
4. **Off-peak Scaling**: Scale down during low-usage periods

## Security Considerations

### Database Security
- ✅ Read-only access for WrenAI user
- ✅ Schema separation (wrenai namespace)
- ✅ Encrypted credentials in Railway environment

### Network Security  
- ✅ Private network communication between services
- ✅ No external exposure of internal services
- ✅ Railway-managed SSL/TLS termination

### API Key Security
- ✅ Environment variable encryption
- ✅ No hardcoded credentials in code
- ✅ Audit trail for API usage

## Success Metrics

After successful deployment, you should be able to:

✅ **Access WrenAI Interface**: Via public Railway domain  
✅ **Connect to SecondChef Data**: See all your tables and data  
✅ **Ask Natural Language Questions**: Get SQL responses  
✅ **Generate Insights**: Charts and business intelligence  
✅ **Model Relationships**: Visual data relationship mapping  
✅ **Real-time Analysis**: Query live SecondChef data  

## Support and Next Steps

### Getting Help
- **Railway Support**: For infrastructure issues
- **WrenAI Documentation**: https://docs.getwren.ai
- **OpenAI Support**: For API-related issues
- **GitHub Issues**: For integration-specific problems

### Advanced Integration
After basic deployment, consider:
- **API Integration**: Embed WrenAI insights in SecondChef app
- **Automated Reports**: Schedule regular business intelligence reports
- **Custom Dashboards**: Build SecondChef-specific analytics views
- **Webhook Integration**: Real-time data synchronization

### Training and Adoption
- **User Training**: Teach your team to use natural language queries  
- **Business Context**: Add domain-specific descriptions to your data model
- **Query Templates**: Create common business question templates
- **Dashboard Creation**: Build executive-level reporting dashboards

🎉 **Congratulations!** You now have AI-powered business intelligence running alongside your SecondChef application!