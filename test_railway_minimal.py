#!/usr/bin/env python3
"""
Minimal Railway test - check if basic setup works
"""

import os
import sys
from dotenv import load_dotenv

def main():
    print("🔬 MINIMAL RAILWAY TEST")
    print("=" * 30)
    
    # Load environment
    try:
        load_dotenv('tender.env')
        print("✅ Environment loaded")
    except Exception as e:
        print(f"❌ Environment load failed: {e}")
        return False
    
    # Check critical variables
    supabase_url = os.getenv('SUPABASE_URL')
    supabase_key = os.getenv('SUPABASE_KEY')
    
    if not supabase_url:
        print("❌ SUPABASE_URL not set")
        return False
    if not supabase_key:
        print("❌ SUPABASE_KEY not set")
        return False
    
    print(f"✅ SUPABASE_URL: {supabase_url[:30]}...")
    print(f"✅ SUPABASE_KEY: {supabase_key[:20]}...")
    
    # Test import
    try:
        sys.path.append('.')
        from src.database.supabase_client import SupabaseClient
        print("✅ SupabaseClient import OK")
    except Exception as e:
        print(f"❌ Import failed: {e}")
        return False
    
    # Test connection
    try:
        db = SupabaseClient()
        print("✅ SupabaseClient created")
        
        result = db.test_connection()
        print(f"✅ Connection test: {result}")
        
        if result:
            print("🎉 ALL TESTS PASSED!")
            return True
        else:
            print("❌ Connection failed")
            return False
            
    except Exception as e:
        print(f"❌ Connection test failed: {e}")
        return False

if __name__ == "__main__":
    success = main()
    print(f"\nResult: {'SUCCESS' if success else 'FAILED'}")
    sys.exit(0 if success else 1)