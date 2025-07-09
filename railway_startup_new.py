#!/usr/bin/env python3
"""
Railway startup script z environment validation
"""

import os
import sys
import subprocess
from dotenv import load_dotenv

print("🚂 Railway Startup Script")
print("=" * 40)

# Get Railway port
port = os.getenv('PORT', '8080')
print(f"🔌 Port: {port}")

# Load environment variables
try:
    load_dotenv('tender.env')
    print("✅ Loaded tender.env file")
except:
    print("ℹ️  No tender.env file (Railway uses system environment)")

print("\n🔍 Environment Variables:")
env_vars = ['SUPABASE_URL', 'SUPABASE_KEY', 'SAM_GOV_API_KEY', 'TED_API_KEY']
all_present = True

for var in env_vars:
    value = os.getenv(var)
    if value:
        masked = f"{value[:10]}...{value[-5:]}" if len(value) > 15 else "***SET***"
        print(f"  ✅ {var}: {masked}")
    else:
        print(f"  ❌ {var}: NOT SET")
        all_present = False

if not all_present:
    print("❌ Missing environment variables!")
    sys.exit(1)

print("\n🧪 Testing Environment Loading:")
try:
    # Test environment loading
    result = subprocess.run([sys.executable, 'railway_env_test.py'], 
                          capture_output=True, text=True, timeout=30)
    
    print(result.stdout)
    if result.stderr:
        print("STDERR:", result.stderr)
        
    if result.returncode != 0:
        print("❌ Environment test failed!")
        sys.exit(1)
        
except Exception as e:
    print(f"❌ Environment test error: {e}")
    sys.exit(1)

print("\n🗄️  TESTING SUPABASE CONNECTION")
print("-" * 30)

try:
    # Test Supabase connection
    result = subprocess.run([sys.executable, 'debug_env.py'], 
                          capture_output=True, text=True, timeout=60)
    
    print(result.stdout)
    if result.stderr:
        print("STDERR:", result.stderr)
        
    if "Connection test: False" in result.stdout:
        print("❌ Supabase connection failed!")
        print("⚠️  Starting application anyway...")
        
except Exception as e:
    print(f"❌ Debug failed: {e}")
    print("⚠️  Starting application anyway...")

print("\n🚀 Starting Streamlit...")
print(f"📍 URL: http://0.0.0.0:{port}")

# Start Streamlit
os.execvp('streamlit', [
    'streamlit', 
    'run', 
    'src/gui/streamlit_app.py',
    '--server.port', str(port),
    '--server.address', '0.0.0.0',
    '--server.headless', 'true',
    '--server.enableCORS', 'false',
    '--server.enableXsrfProtection', 'false'
])

def main():
    """Main function entry point"""
    print("🚀 Railway startup completed")
    return True

if __name__ == "__main__":
    main()