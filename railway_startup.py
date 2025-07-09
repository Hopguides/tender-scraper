#!/usr/bin/env python3
"""
Railway startup script for Tender Scraper
Handles port configuration and environment setup
"""

import os
import sys
import subprocess
import time

def main():
    print("🚂 Railway Startup Script")
    print("=" * 40)
    
    # Get port from Railway environment
    port = os.getenv('PORT', '8000')
    print(f"🔌 Port: {port}")
    
    # Debug environment variables
    print("\n🔍 Environment Variables:")
    env_vars = ['SUPABASE_URL', 'SUPABASE_KEY', 'SAM_GOV_API_KEY', 'TED_API_KEY']
    for var in env_vars:
        value = os.getenv(var)
        if value:
            masked = f"{value[:10]}...{value[-5:]}" if len(value) > 15 else "***SET***"
            print(f"  ✅ {var}: {masked}")
        else:
            print(f"  ❌ {var}: NOT SET")
    
    # Test environment loading
    print("\n🧪 Testing Environment Loading:")
    try:
        sys.path.append('/app')
        from debug_env import main as debug_main
        debug_main()
    except Exception as e:
        print(f"❌ Debug failed: {e}")
    
    # Start Streamlit
    print(f"\n🚀 Starting Streamlit on port {port}...")
    
    # Build streamlit command
    cmd = [
        'streamlit', 'run', 'src/gui/streamlit_app.py',
        f'--server.port={port}',
        '--server.address=0.0.0.0',
        '--server.headless=true',
        '--server.enableCORS=false',
        '--server.enableXsrfProtection=false',
        '--server.maxUploadSize=200'
    ]
    
    print(f"Command: {' '.join(cmd)}")
    
    # Execute streamlit
    try:
        os.execvp('streamlit', cmd)
    except Exception as e:
        print(f"❌ Failed to start Streamlit: {e}")
        sys.exit(1)

if __name__ == "__main__":
    main()