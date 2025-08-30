# SecondChef WrenAI Integration

AI-powered business intelligence and natural language SQL interface for SecondChef data analysis.

## Overview

This repository contains the WrenAI deployment configuration for integration with the existing SecondChef v6 Railway project. WrenAI provides natural language querying capabilities and relationship mapping for SecondChef's database.

## Architecture

WrenAI integrates with SecondChef infrastructure by:
- Sharing the existing PostgreSQL database
- Adding 5 new services to the SecondChef v6 Railway project
- Providing AI-powered SQL generation with GPT-5
- Enabling visual data relationship mapping

## Services

### Core WrenAI Services
1. **Qdrant** - Vector database for semantic search
2. **Wren Engine** - Query processing engine
3. **Wren AI Service** - LLM integration with GPT-5
4. **Ibis Server** - Data transformation engine
5. **Wren UI** - Web interface for natural language queries

### Shared Infrastructure
- **PostgreSQL** - Existing SecondChef database (shared)
- **Redis** - Existing caching layer (shared)

## Features

- **Natural Language to SQL**: Ask questions about SecondChef data in plain English
- **Visual Data Modeling**: Map relationships between SecondChef database tables
- **GPT-5 Integration**: Latest AI models for accurate query generation
- **Business Intelligence**: Generate charts and insights from SecondChef data
- **Semantic Search**: Context-aware query understanding

## Deployment

This repository is designed to deploy to your existing **SecondChef v6** Railway project as additional services.

### Prerequisites

- Existing SecondChef v6 Railway project
- Railway Pro plan (required for additional services)
- OpenAI API key with GPT-5 access
- GitHub repository connection

### Quick Start

1. **Connect Repository**:
   ```bash
   # In Railway dashboard, add new services from this GitHub repository
   ```

2. **Deploy Services**:
   - Deploy in order: Qdrant → Wren Engine → Ibis Server → Wren AI Service → Wren UI
   - Each service uses its respective Dockerfile

3. **Configure Environment**:
   - Use existing PostgreSQL database connection
   - Set OpenAI API key for GPT-5
   - Configure inter-service communication

4. **Access Interface**:
   - WrenAI UI will be available at your assigned Railway domain
   - Connect to SecondChef database and start modeling relationships

## Repository Structure

```
secondchef-wrenai/
├── README.md                    # This file
├── railway.json                 # Railway project configuration
├── config.yaml                  # WrenAI AI service configuration
├── .env.example                 # Environment variable template
├── dockerfiles/
│   ├── Dockerfile.qdrant        # Vector database
│   ├── Dockerfile.wren-engine   # Query engine
│   ├── Dockerfile.wren-ai-service # AI service
│   ├── Dockerfile.ibis-server   # Data transformation
│   └── Dockerfile.wren-ui       # Frontend interface
├── docs/
│   ├── DEPLOYMENT.md            # Detailed deployment guide
│   ├── ENVIRONMENT_VARIABLES.md # Environment configuration
│   └── INTEGRATION.md           # SecondChef integration guide
└── scripts/
    └── deploy.sh                # Deployment helper script
```

## Environment Configuration

Key environment variables for SecondChef integration:

```bash
# Database (shared with SecondChef)
DATABASE_URL=${{Postgres.DATABASE_URL}}

# AI Configuration
OPENAI_API_KEY=your_openai_api_key
GENERATION_MODEL=gpt-5-2025-08-07

# Service Communication (Railway private domains)
WREN_ENGINE_ENDPOINT=http://${{wren-engine.RAILWAY_PRIVATE_DOMAIN}}:8080
WREN_AI_ENDPOINT=http://${{wren-ai-service.RAILWAY_PRIVATE_DOMAIN}}:5555
```

## Integration Benefits

### For SecondChef
- **Data Insights**: Analyze customer behavior, orders, and business metrics
- **Natural Language Analytics**: Ask questions like "What are our top-selling items this month?"
- **Relationship Discovery**: Visualize connections between customers, orders, and products
- **Business Intelligence**: Generate automated reports and dashboards

### Technical Benefits
- **Shared Infrastructure**: Cost-effective deployment using existing database
- **Unified Management**: All services in one Railway project
- **Direct Data Access**: No data replication or sync complexity
- **Scalable Architecture**: Independent scaling of analytics workloads

## Usage Examples

Once deployed, you can ask WrenAI questions about your SecondChef data:

- "What are the most popular dishes this week?"
- "Show me customer retention trends"
- "Which locations have the highest revenue?"
- "What ingredients are used most frequently?"

## Support

- **Documentation**: See `docs/` directory for detailed guides
- **Issues**: Report issues in this repository
- **Railway Support**: For infrastructure-related questions

## Cost Estimation

Additional monthly costs for WrenAI services:
- Railway Pro plan upgrade: ~$20/month
- Additional compute resources: ~$80-120/month
- OpenAI API usage: Variable based on query volume
- **Total**: ~$100-140/month additional to existing SecondChef costs

## License

This integration follows WrenAI's Apache 2.0 license.