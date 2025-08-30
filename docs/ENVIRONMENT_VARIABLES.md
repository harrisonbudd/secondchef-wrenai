# SecondChef WrenAI Environment Variables

Complete reference for all environment variables needed for SecondChef WrenAI integration.

## Variable Categories

### 🔴 Required Variables
These must be set for the system to function.

### 🟡 Recommended Variables  
These should be configured for optimal performance.

### 🟢 Optional Variables
These can be left at default values.

---

## Service-Specific Variables

### 1. Qdrant (Vector Database)

#### Environment Variables
```bash
# 🔴 Required
QDRANT__SERVICE__HTTP_PORT=6333
QDRANT__SERVICE__GRPC_PORT=6334

# 🟢 Optional
QDRANT__STORAGE__STORAGE_PATH=/qdrant/storage
```

#### Railway Configuration
```bash
Service Name: qdrant
Port: 6333 (Railway auto-assigns public port)
Health Check: /health
```

---

### 2. Wren Engine (Query Processor)

#### Environment Variables
```bash
# 🔴 Required
WREN_ENGINE_PORT=8080
WREN_ENGINE_SQL_PORT=7432
DATABASE_URL=${{Postgres.DATABASE_URL}}

# 🟢 Optional
ENGINE_TIMEOUT=30
```

#### Railway Configuration
```bash
Service Name: wren-engine
Port: 8080 (Railway auto-assigns public port)
Health Check: /v1/health
Dependencies: Postgres database
```

---

### 3. Ibis Server (Data Transformation)

#### Environment Variables
```bash
# 🔴 Required
IBIS_SERVER_PORT=8000
WREN_ENGINE_ENDPOINT=http://${{wren-engine.RAILWAY_PRIVATE_DOMAIN}}:8080

# 🟢 Optional
IBIS_TIMEOUT=45
```

#### Railway Configuration
```bash
Service Name: ibis-server
Port: 8000 (Railway auto-assigns public port)
Health Check: /health
Dependencies: wren-engine service
```

---

### 4. Wren AI Service (LLM Processing)

#### Environment Variables
```bash
# 🔴 Required - Core Configuration
PYTHONUNBUFFERED=1
CONFIG_PATH=/app/config.yaml
WREN_AI_SERVICE_PORT=5555

# 🔴 Required - Service Communication
QDRANT_HOST=${{qdrant.RAILWAY_PRIVATE_DOMAIN}}
SHOULD_FORCE_DEPLOY=1

# 🔴 Required - AI Configuration
OPENAI_API_KEY=your_openai_api_key_here
GENERATION_MODEL=gpt-5-2025-08-07

# 🟡 Recommended - Observability
LANGFUSE_SECRET_KEY=sk-lf-...
LANGFUSE_PUBLIC_KEY=pk-lf-...
LANGFUSE_HOST=https://cloud.langfuse.com
LANGFUSE_ENABLE=true

# 🟢 Optional - Performance Tuning
QUERY_CACHE_MAXSIZE=1000
QUERY_CACHE_TTL=3600
MAX_SQL_CORRECTION_RETRIES=3
LOGGING_LEVEL=INFO
```

#### Railway Configuration
```bash
Service Name: wren-ai-service
Port: 5555 (Railway auto-assigns public port)
Health Check: /health
Dependencies: qdrant service
```

---

### 5. Wren UI (Frontend Interface)

#### Environment Variables
```bash
# 🔴 Required - Database Configuration
DB_TYPE=postgresql
DATABASE_URL=${{Postgres.DATABASE_URL}}

# 🔴 Required - Service Endpoints
WREN_ENGINE_ENDPOINT=http://${{wren-engine.RAILWAY_PRIVATE_DOMAIN}}:8080
WREN_AI_ENDPOINT=http://${{wren-ai-service.RAILWAY_PRIVATE_DOMAIN}}:5555
IBIS_SERVER_ENDPOINT=http://${{ibis-server.RAILWAY_PRIVATE_DOMAIN}}:8000

# 🔴 Required - User Configuration
USER_UUID=12345678-1234-1234-1234-123456789abc

# 🟡 Recommended - LLM Configuration
GENERATION_MODEL=gpt-5-2025-08-07

# 🟡 Recommended - Product Configuration  
WREN_PRODUCT_VERSION=0.27.0
WREN_ENGINE_VERSION=0.18.3
WREN_AI_SERVICE_VERSION=0.27.1
WREN_UI_VERSION=0.31.1

# 🟡 Recommended - SecondChef Integration
PROJECT_NAME=SecondChef
INTEGRATION_TYPE=business-intelligence

# 🟡 Recommended - Client-side Variables
NEXT_PUBLIC_USER_UUID=12345678-1234-1234-1234-123456789abc
NEXT_PUBLIC_TELEMETRY_ENABLED=false

# 🟢 Optional - Telemetry (Disable for privacy)
TELEMETRY_ENABLED=false
POSTHOG_API_KEY=
POSTHOG_HOST=

# 🟢 Optional - Experimental Features
EXPERIMENTAL_ENGINE_RUST_VERSION=false
```

#### Railway Configuration
```bash
Service Name: wren-ui
Port: 3000 (This will be your main access point)
Health Check: /api/health
Dependencies: All other WrenAI services + Postgres
```

---

## Variable Templates for Copy-Paste

### Quick Setup Template

Copy these variables into Railway for each service:

#### For Qdrant Service:
```bash
QDRANT__SERVICE__HTTP_PORT=6333
QDRANT__SERVICE__GRPC_PORT=6334
```

#### For Wren Engine Service:
```bash
WREN_ENGINE_PORT=8080
WREN_ENGINE_SQL_PORT=7432
DATABASE_URL=${{Postgres.DATABASE_URL}}
```

#### For Ibis Server Service:
```bash
IBIS_SERVER_PORT=8000
WREN_ENGINE_ENDPOINT=http://${{wren-engine.RAILWAY_PRIVATE_DOMAIN}}:8080
```

#### For Wren AI Service Service:
```bash
PYTHONUNBUFFERED=1
CONFIG_PATH=/app/config.yaml
WREN_AI_SERVICE_PORT=5555
QDRANT_HOST=${{qdrant.RAILWAY_PRIVATE_DOMAIN}}
SHOULD_FORCE_DEPLOY=1
OPENAI_API_KEY=sk-your-actual-openai-key-here
GENERATION_MODEL=gpt-5-2025-08-07
LOGGING_LEVEL=INFO
```

#### For Wren UI Service:
```bash
DB_TYPE=postgresql
DATABASE_URL=${{Postgres.DATABASE_URL}}
WREN_ENGINE_ENDPOINT=http://${{wren-engine.RAILWAY_PRIVATE_DOMAIN}}:8080
WREN_AI_ENDPOINT=http://${{wren-ai-service.RAILWAY_PRIVATE_DOMAIN}}:5555
IBIS_SERVER_ENDPOINT=http://${{ibis-server.RAILWAY_PRIVATE_DOMAIN}}:8000
USER_UUID=GENERATE_UUID_V4_HERE
GENERATION_MODEL=gpt-5-2025-08-07
WREN_PRODUCT_VERSION=0.27.0
WREN_ENGINE_VERSION=0.18.3
WREN_AI_SERVICE_VERSION=0.27.1
WREN_UI_VERSION=0.31.1
PROJECT_NAME=SecondChef
INTEGRATION_TYPE=business-intelligence
NEXT_PUBLIC_USER_UUID=GENERATE_UUID_V4_HERE
TELEMETRY_ENABLED=false
NEXT_PUBLIC_TELEMETRY_ENABLED=false
EXPERIMENTAL_ENGINE_RUST_VERSION=false
```

---

## Variable Details and Examples

### Database Configuration

#### DATABASE_URL Format
```bash
# Railway Postgres format (auto-provided)
DATABASE_URL=postgresql://username:password@hostname:port/database

# Example:  
DATABASE_URL=postgresql://postgres:password123@postgres.railway.internal:5432/railway
```

#### Custom Database Schema
```bash
# Optional: Use separate schema for WrenAI metadata
WREN_DATABASE_SCHEMA=wrenai
```

### LLM Configuration

#### Supported Models
```bash
# GPT-5 Models (Recommended)
GENERATION_MODEL=gpt-5-2025-08-07          # Full GPT-5 model
GENERATION_MODEL=gpt-5-mini-2025-08-07     # Faster, cheaper GPT-5
GENERATION_MODEL=gpt-5-nano-2025-08-07     # Smallest GPT-5

# Fallback Models
GENERATION_MODEL=gpt-4o                     # GPT-4 Turbo
GENERATION_MODEL=gpt-4o-mini                # GPT-4 Mini
```

#### OpenAI API Key
```bash
# Required format
OPENAI_API_KEY=sk-proj-...your-key-here...

# Verify your key has GPT-5 access:
# https://platform.openai.com/settings/limits
```

### User Configuration

#### UUID Generation
```bash
# Generate UUID v4 at: https://www.uuidgenerator.net/
# Example:
USER_UUID=550e8400-e29b-41d4-a716-446655440000
NEXT_PUBLIC_USER_UUID=550e8400-e29b-41d4-a716-446655440000

# Must be the same for both variables
```

### Service Communication

#### Railway Private Domains
```bash
# Railway automatically resolves these:
${{qdrant.RAILWAY_PRIVATE_DOMAIN}}          # → qdrant.railway.internal
${{wren-engine.RAILWAY_PRIVATE_DOMAIN}}     # → wren-engine.railway.internal  
${{wren-ai-service.RAILWAY_PRIVATE_DOMAIN}} # → wren-ai-service.railway.internal

# Full endpoint examples:
QDRANT_HOST=qdrant.railway.internal
WREN_ENGINE_ENDPOINT=http://wren-engine.railway.internal:8080
```

### Performance Tuning

#### Cache Configuration
```bash
# Query result caching
QUERY_CACHE_MAXSIZE=1000        # Number of cached queries
QUERY_CACHE_TTL=3600           # Cache lifetime in seconds (1 hour)

# Retrieval performance  
TABLE_RETRIEVAL_SIZE=15         # Max tables returned per query
TABLE_COLUMN_RETRIEVAL_SIZE=150 # Max columns analyzed
COLUMN_INDEXING_BATCH_SIZE=75   # Indexing batch size
```

#### Similarity Thresholds
```bash
# Fine-tune AI relevance (0.0 to 1.0)
HISTORICAL_QUESTION_RETRIEVAL_SIMILARITY_THRESHOLD=0.85  # Stricter matching
SQL_PAIRS_SIMILARITY_THRESHOLD=0.75                      # SQL example matching  
INSTRUCTIONS_SIMILARITY_THRESHOLD=0.7                    # Business rule matching
```

### Observability Configuration

#### LangFuse (LLM Monitoring)
```bash
# Sign up at: https://cloud.langfuse.com
LANGFUSE_SECRET_KEY=sk-lf-your-secret-key
LANGFUSE_PUBLIC_KEY=pk-lf-your-public-key
LANGFUSE_HOST=https://cloud.langfuse.com
LANGFUSE_ENABLE=true
```

#### Logging
```bash
LOGGING_LEVEL=INFO              # DEBUG, INFO, WARN, ERROR
DEVELOPMENT=false               # Set to true for development mode
PYTHONUNBUFFERED=1             # Ensure Python logs appear in Railway
```

---

## Validation and Testing

### Environment Variable Validation

#### Required Variables Checklist
- [ ] `OPENAI_API_KEY` set and valid
- [ ] `USER_UUID` generated (UUID v4 format)
- [ ] `DATABASE_URL` configured (Railway auto-provides)
- [ ] Service endpoints configured with Railway private domains

#### Test Variable Resolution
```bash
# Test from Railway CLI
railway run -s wren-ui -- printenv | grep WREN
railway run -s wren-ai-service -- printenv | grep OPENAI
railway run -s wren-engine -- printenv | grep DATABASE
```

### Connection Testing

#### Database Connection
```bash
railway run -s wren-ui -- psql $DATABASE_URL -c "SELECT current_database();"
```

#### Service Communication
```bash
railway run -s wren-ui -- curl http://wren-engine.railway.internal:8080/v1/health
railway run -s wren-ai-service -- curl http://qdrant.railway.internal:6333/health
```

#### OpenAI API Connectivity
```bash
railway run -s wren-ai-service -- python -c "
import openai
import os
client = openai.OpenAI(api_key=os.getenv('OPENAI_API_KEY'))
print(client.models.list().data[0].id)
"
```

---

## Security Best Practices

### Sensitive Variables
```bash
# ✅ Use Railway environment variables (encrypted)
OPENAI_API_KEY=sk-proj-...
LANGFUSE_SECRET_KEY=sk-lf-...
DATABASE_URL=${{Postgres.DATABASE_URL}}

# ❌ Never hardcode in Dockerfile or code  
```

### Access Control
```bash
# Database user with limited permissions
# Created by database-integration.sql script
DB_USER=wrenai_user  # Read-only access to SecondChef data
```

### Network Security
```bash
# ✅ Use Railway private domains for internal communication
WREN_ENGINE_ENDPOINT=http://wren-engine.railway.internal:8080

# ❌ Avoid public endpoints for internal communication
WREN_ENGINE_ENDPOINT=https://wren-engine-xxx.railway.app
```

---

## Troubleshooting Variables

### Common Variable Issues

#### 1. Service Not Found Errors
```bash
# Problem: Service name mismatch
QDRANT_HOST=${{qdrant-vector-db.RAILWAY_PRIVATE_DOMAIN}}

# Solution: Use exact Railway service name
QDRANT_HOST=${{qdrant.RAILWAY_PRIVATE_DOMAIN}}
```

#### 2. Database Connection Failures
```bash
# Check DATABASE_URL format
railway run -s wren-ui -- echo $DATABASE_URL

# Should look like: postgresql://user:pass@host:port/db
```

#### 3. OpenAI API Issues
```bash
# Verify API key format
railway run -s wren-ai-service -- echo $OPENAI_API_KEY | head -c 20

# Should start with: sk-proj- or sk-
```

#### 4. UUID Format Issues
```bash
# Verify UUID format (36 characters with dashes)
railway run -s wren-ui -- echo $USER_UUID | wc -c

# Should return: 37 (36 chars + newline)
```

### Variable Debugging Commands

```bash
# List all environment variables for a service
railway env -s wren-ui

# Check specific variable
railway run -s wren-ui -- echo $GENERATION_MODEL

# Test variable resolution
railway run -s wren-ui -- env | grep -E "(WREN|OPENAI|DATABASE)"
```

---

## Integration with SecondChef

### SecondChef-Specific Variables

```bash
# Business Context
PROJECT_NAME=SecondChef
PROJECT_DOMAIN=food_delivery
BUSINESS_TYPE=restaurant_platform
INTEGRATION_TYPE=business-intelligence

# Data Analysis Focus
ENABLE_CUSTOMER_ANALYTICS=true
ENABLE_ORDER_ANALYTICS=true  
ENABLE_INVENTORY_ANALYTICS=true
ENABLE_FINANCIAL_ANALYTICS=true
```

### Cross-Service Integration
```bash
# Optional: Connect to existing SecondChef services
SECONDCHEF_API_ENDPOINT=http://${{SecondChef-Staging.RAILWAY_PRIVATE_DOMAIN}}
REDIS_URL=${{Redis-Deliversect-Webh.RAILWAY_PRIVATE_DOMAIN}}:6379
```

This completes the environment variable configuration for SecondChef WrenAI integration! 🎉