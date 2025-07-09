#!/bin/bash

echo "🚂 Railway Startup Script"
echo "========================"

# Debug environment variables
echo "🔍 Environment Variables:"
echo "SUPABASE_URL: ${SUPABASE_URL:0:30}..."
echo "SUPABASE_KEY: ${SUPABASE_KEY:0:20}..."
echo "SAM_GOV_API_KEY: ${SAM_GOV_API_KEY:0:20}..."
echo "TED_API_KEY: ${TED_API_KEY:0:20}..."
echo "PORT: $PORT"

# Test environment loading
echo "🧪 Testing environment loading..."
python3 debug_env.py

# Start Streamlit
echo "🚀 Starting Streamlit..."
streamlit run src/gui/streamlit_app.py \
  --server.port=${PORT:-8000} \
  --server.address=0.0.0.0 \
  --server.headless=true \
  --server.enableCORS=false \
  --server.enableXsrfProtection=false