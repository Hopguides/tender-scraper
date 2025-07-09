#!/bin/bash

echo "🚀 Deploying Supabase client fixes..."

git add .
git commit -m "Fix Supabase client proxy error for Railway

✅ Updated supabase from 2.3.4 to 2.7.0
✅ Added explicit client options for Railway compatibility
✅ Added fallback client initialization
✅ Enhanced debug output with traceback

This should fix the proxy argument error in Railway deployment."

git push

echo "✅ Deployed to GitHub! Railway will auto-redeploy."