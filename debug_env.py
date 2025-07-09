#!/usr/bin/env python3
"""
Debug script za Railway environment variables
"""

import os
import sys
from dotenv import load_dotenv

# Load environment variables - Railway uses system env, local uses tender.env
try:
    load_dotenv('tender.env')  # For local development
    print("✅ Loaded tender.env file")
except:
    print("ℹ️  No tender.env file (Railway uses system environment)")

load_dotenv()  # Load from system environment

print("🔍 ENVIRONMENT VARIABLES DEBUG")
print("=" * 50)

# Check critical variables
env_vars = [
    'SUPABASE_URL',
    'SUPABASE_KEY', 
    'SAM_GOV_API_KEY',
    'TED_API_KEY',
    'LOG_LEVEL',
    'DEFAULT_LIMIT',
    'MAX_RETRIES'
]

for var in env_vars:
    value = os.getenv(var)
    if value:
        # Show first/last 5 chars for security
        if len(value) > 10:
            masked_value = f"{value[:5]}...{value[-5:]}"
        else:
            masked_value = "***SET***"
        print(f"✅ {var}: {masked_value}")
    else:
        print(f"❌ {var}: NOT SET")

print("\n🗄️  TESTING SUPABASE CONNECTION")
print("-" * 30)

try:
    # Add src to path
    sys.path.append(os.path.dirname(os.path.abspath(__file__)))
    
    from src.database.supabase_client import SupabaseClient
    
    print("✅ SupabaseClient import successful")
    
    # Test connection
    try:
        print("Creating SupabaseClient...")
        db = SupabaseClient()
        print("✅ SupabaseClient initialized")
        
        print("Testing connection...")
        result = db.test_connection()
        print(f"✅ Connection test: {result}")
        
        if result:
            print("Getting statistics...")
            stats = db.get_statistics()
            print(f"✅ Stats: {stats}")
        
    except Exception as e:
        print(f"❌ SupabaseClient error: {e}")
        import traceback
        traceback.print_exc()
        
except Exception as e:
    print(f"❌ Import error: {e}")
    import traceback
    traceback.print_exc()

print("\n🎯 DEBUG COMPLETE")

def main():
    """Main function for Railway startup"""
    print("🚀 Debug environment check completed")
    return True

if __name__ == "__main__":
    main()