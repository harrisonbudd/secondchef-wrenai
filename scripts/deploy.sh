#!/bin/bash

# =============================================================================
# SecondChef WrenAI Deployment Script
# =============================================================================
# Automated deployment script for WrenAI integration with existing SecondChef Railway project

set -e  # Exit on any error
set -u  # Exit on undefined variable

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
PROJECT_NAME="SecondChef v6"
REPO_NAME="secondchef-wrenai"
SERVICES=("qdrant" "wren-engine" "ibis-server" "wren-ai-service" "wren-ui")

# =============================================================================
# Helper Functions
# =============================================================================

print_header() {
    echo -e "${BLUE}"
    echo "=================================="
    echo "$1"
    echo "=================================="
    echo -e "${NC}"
}

print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

check_prerequisites() {
    print_header "Checking Prerequisites"
    
    # Check Railway CLI
    if ! command -v railway &> /dev/null; then
        print_error "Railway CLI is not installed"
        echo "Install it with: npm install -g @railway/cli"
        exit 1
    fi
    print_success "Railway CLI found"
    
    # Check if logged in to Railway
    if ! railway whoami &> /dev/null; then
        print_error "Not logged in to Railway"
        echo "Please run: railway login"
        exit 1
    fi
    print_success "Railway authentication verified"
    
    # Check if in correct directory
    if [[ ! -f "railway.json" ]]; then
        print_error "Not in secondchef-wrenai repository directory"
        echo "Please cd to the secondchef-wrenai directory"
        exit 1
    fi
    print_success "Repository structure verified"
}

check_openai_key() {
    print_header "Validating OpenAI Configuration"
    
    if [[ -z "${OPENAI_API_KEY:-}" ]]; then
        print_error "OPENAI_API_KEY environment variable not set"
        echo "Please set your OpenAI API key:"
        echo "export OPENAI_API_KEY='sk-your-key-here'"
        exit 1
    fi
    
    # Validate API key format
    if [[ ! "$OPENAI_API_KEY" =~ ^sk-(proj-)?[a-zA-Z0-9]{32,} ]]; then
        print_error "Invalid OpenAI API key format"
        echo "API key should start with 'sk-' or 'sk-proj-'"
        exit 1
    fi
    
    print_success "OpenAI API key format valid"
}

generate_uuid() {
    if command -v uuidgen &> /dev/null; then
        uuidgen | tr '[:upper:]' '[:lower:]'
    elif command -v python3 &> /dev/null; then
        python3 -c "import uuid; print(str(uuid.uuid4()))"
    else
        print_error "Cannot generate UUID. Please install uuidgen or python3"
        exit 1
    fi
}

link_railway_project() {
    print_header "Linking to Railway Project"
    
    # Check if already linked
    if railway status &> /dev/null; then
        print_info "Already linked to Railway project"
        return 0
    fi
    
    print_info "Linking to existing SecondChef Railway project..."
    railway link
    
    print_success "Railway project linked"
}

deploy_service() {
    local service_name=$1
    local dockerfile_path="dockerfiles/Dockerfile.$service_name"
    
    print_header "Deploying $service_name"
    
    # Check if service exists
    if railway status -s "$service_name" &> /dev/null; then
        print_warning "Service $service_name already exists, updating..."
    else
        print_info "Creating new service: $service_name"
        railway service create "$service_name"
    fi
    
    # Deploy the service
    print_info "Deploying $service_name with dockerfile: $dockerfile_path"
    railway up -s "$service_name" -f "$dockerfile_path"
    
    print_success "Service $service_name deployed"
}

configure_environment_variables() {
    print_header "Configuring Environment Variables"
    
    # Generate UUID for this deployment
    USER_UUID=$(generate_uuid)
    print_info "Generated USER_UUID: $USER_UUID"
    
    # Configure Qdrant
    print_info "Configuring qdrant environment..."
    railway variables set -s qdrant \
        QDRANT__SERVICE__HTTP_PORT=6333 \
        QDRANT__SERVICE__GRPC_PORT=6334
    
    # Configure Wren Engine
    print_info "Configuring wren-engine environment..."
    railway variables set -s wren-engine \
        WREN_ENGINE_PORT=8080 \
        WREN_ENGINE_SQL_PORT=7432
    
    # Configure Ibis Server
    print_info "Configuring ibis-server environment..."
    railway variables set -s ibis-server \
        IBIS_SERVER_PORT=8000
    
    # Configure Wren AI Service
    print_info "Configuring wren-ai-service environment..."
    railway variables set -s wren-ai-service \
        PYTHONUNBUFFERED=1 \
        CONFIG_PATH=/app/config.yaml \
        WREN_AI_SERVICE_PORT=5555 \
        SHOULD_FORCE_DEPLOY=1 \
        OPENAI_API_KEY="$OPENAI_API_KEY" \
        GENERATION_MODEL=gpt-5-2025-08-07 \
        LOGGING_LEVEL=INFO
    
    # Configure Wren UI
    print_info "Configuring wren-ui environment..."
    railway variables set -s wren-ui \
        DB_TYPE=postgresql \
        USER_UUID="$USER_UUID" \
        GENERATION_MODEL=gpt-5-2025-08-07 \
        WREN_PRODUCT_VERSION=0.27.0 \
        WREN_ENGINE_VERSION=0.18.3 \
        WREN_AI_SERVICE_VERSION=0.27.1 \
        WREN_UI_VERSION=0.31.1 \
        PROJECT_NAME=SecondChef \
        INTEGRATION_TYPE=business-intelligence \
        NEXT_PUBLIC_USER_UUID="$USER_UUID" \
        TELEMETRY_ENABLED=false \
        NEXT_PUBLIC_TELEMETRY_ENABLED=false \
        EXPERIMENTAL_ENGINE_RUST_VERSION=false
    
    print_success "Environment variables configured"
}

wait_for_service() {
    local service_name=$1
    local max_attempts=30
    local attempt=1
    
    print_info "Waiting for $service_name to be healthy..."
    
    while [[ $attempt -le $max_attempts ]]; do
        if railway logs -s "$service_name" --tail 5 | grep -q "healthy\|ready\|started"; then
            print_success "$service_name is healthy"
            return 0
        fi
        
        echo -n "."
        sleep 10
        attempt=$((attempt + 1))
    done
    
    print_warning "$service_name may not be fully healthy yet"
    print_info "Check logs: railway logs -s $service_name"
}

verify_deployment() {
    print_header "Verifying Deployment"
    
    for service in "${SERVICES[@]}"; do
        print_info "Checking $service status..."
        
        if railway status -s "$service" | grep -q "Active"; then
            print_success "$service is active"
        else
            print_warning "$service may have issues"
            print_info "Check logs: railway logs -s $service"
        fi
    done
    
    # Get Wren UI URL
    print_info "Getting Wren UI access URL..."
    if wren_ui_url=$(railway domain -s wren-ui 2>/dev/null); then
        print_success "Wren UI available at: $wren_ui_url"
    else
        print_info "Wren UI URL will be available once deployment completes"
        print_info "Check Railway dashboard for the public domain"
    fi
}

print_next_steps() {
    print_header "Deployment Complete! 🎉"
    
    echo -e "${GREEN}"
    echo "✅ All WrenAI services deployed to SecondChef Railway project"
    echo -e "${NC}"
    
    echo "Next steps:"
    echo "1. 📊 Access Wren UI interface via Railway dashboard"
    echo "2. 🔗 Connect to your SecondChef PostgreSQL database"
    echo "3. 📈 Model your data relationships"
    echo "4. 💬 Start asking natural language questions!"
    echo ""
    
    echo "Useful commands:"
    echo "• View logs: railway logs -s [service-name]"
    echo "• Check status: railway status"
    echo "• Update service: railway up -s [service-name]"
    echo ""
    
    echo "Documentation:"
    echo "• Deployment Guide: docs/DEPLOYMENT.md"
    echo "• Environment Variables: docs/ENVIRONMENT_VARIABLES.md"
    echo "• Service Communication: docs/SERVICE_COMMUNICATION.md"
    echo ""
    
    print_warning "Important: Run database-integration.sql on your Postgres database"
    print_info "This sets up WrenAI permissions and sample analytics views"
}

# =============================================================================
# Main Deployment Flow
# =============================================================================

main() {
    print_header "SecondChef WrenAI Deployment"
    echo "This script will deploy WrenAI to your existing SecondChef Railway project"
    echo ""
    
    # Confirmation
    read -p "Continue with deployment? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_info "Deployment cancelled"
        exit 0
    fi
    
    # Run deployment steps
    check_prerequisites
    check_openai_key  
    link_railway_project
    
    # Deploy services in dependency order
    deploy_service "qdrant"
    wait_for_service "qdrant"
    
    deploy_service "wren-engine"
    wait_for_service "wren-engine"
    
    deploy_service "ibis-server"
    wait_for_service "ibis-server"
    
    deploy_service "wren-ai-service"
    wait_for_service "wren-ai-service"
    
    deploy_service "wren-ui"
    
    # Configure environment
    configure_environment_variables
    
    # Final verification
    verify_deployment
    print_next_steps
}

# =============================================================================
# Script Entry Point
# =============================================================================

# Handle script arguments
case "${1:-}" in
    --check-only)
        check_prerequisites
        check_openai_key
        print_success "All prerequisites met!"
        ;;
    --env-only)
        configure_environment_variables
        ;;
    --verify-only)
        verify_deployment
        ;;
    --help|-h)
        echo "Usage: $0 [option]"
        echo ""
        echo "Options:"
        echo "  (none)        Full deployment"
        echo "  --check-only  Check prerequisites only"  
        echo "  --env-only    Configure environment variables only"
        echo "  --verify-only Verify existing deployment"
        echo "  --help        Show this help"
        ;;
    *)
        main
        ;;
esac