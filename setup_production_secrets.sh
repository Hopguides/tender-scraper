#!/bin/bash
# Setup Production Secrets for Supabase Edge Functions
# Run this script to deploy all required API keys to production

echo "🔐 SUPABASE PRODUCTION SECRETS SETUP"
echo "===================================="

# Check if supabase CLI is available
if ! command -v supabase &> /dev/null; then
    echo "❌ ERROR: Supabase CLI not found!"
    echo "Install: npm install -g supabase"
    exit 1
fi

# Load local environment variables
if [ -f "tender.env" ]; then
    source tender.env
    echo "✅ Loaded local environment from tender.env"
else
    echo "⚠️  Warning: tender.env not found, using system environment"
fi

# Create temporary .env.production file
echo "📝 Creating production secrets file..."
cat > .env.production << EOF
# API Keys for Edge Functions
OPENROUTER_API_KEY=${OPENROUTER_API_KEY:-""}
GEMINI_API_KEY=${GEMINI_API_KEY:-""}
FIRECRAWL_API_KEY=${FIRECRAWL_API_KEY:-""}
SAM_GOV_API_KEY=${SAM_GOV_API_KEY:-""}

# Additional services (if needed)
ANTHROPIC_API_KEY=${ANTHROPIC_API_KEY:-""}
OPENAI_API_KEY=${OPENAI_API_KEY:-""}
EOF

# Check which secrets are available
echo ""
echo "🔍 CHECKING AVAILABLE SECRETS:"
echo "=============================="

check_secret() {
    local key=$1
    local value=$2
    if [ -n "$value" ] && [ "$value" != "" ]; then
        echo "✅ $key: Available (${#value} chars)"
    else
        echo "❌ $key: Missing or empty"
    fi
}

check_secret "OPENROUTER_API_KEY" "$OPENROUTER_API_KEY"
check_secret "GEMINI_API_KEY" "$GEMINI_API_KEY"  
check_secret "FIRECRAWL_API_KEY" "$FIRECRAWL_API_KEY"
check_secret "SAM_GOV_API_KEY" "$SAM_GOV_API_KEY"

echo ""
read -p "🚀 Deploy these secrets to production? (y/N): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "📤 Deploying secrets to Supabase..."
    
    # Deploy secrets using CLI
    if supabase secrets set --env-file .env.production; then
        echo "✅ Successfully deployed production secrets!"
        
        # List deployed secrets for confirmation
        echo ""
        echo "🔍 DEPLOYED SECRETS VERIFICATION:"
        echo "================================="
        supabase secrets list
        
    else
        echo "❌ Failed to deploy secrets!"
        exit 1
    fi
    
    # Cleanup
    rm -f .env.production
    echo "🧹 Cleaned up temporary files"
    
    echo ""
    echo "🎉 SUCCESS! All secrets deployed to production."
    echo "💡 TIP: Run 'python3 test_deployed_functions.py' to test functions now."
    
else
    rm -f .env.production
    echo "❌ Deployment cancelled."
fi