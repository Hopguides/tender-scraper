#!/usr/bin/env python3
"""
Local test script - simulate Railway environment
"""

import os
import sys
import subprocess
from dotenv import load_dotenv

# Load local environment
load_dotenv('tender.env')

def test_environment():
    print("🧪 LOCAL ENVIRONMENT TEST")
    print("=" * 40)
    
    # Check environment variables
    env_vars = ['SUPABASE_URL', 'SUPABASE_KEY', 'SAM_GOV_API_KEY', 'TED_API_KEY']
    all_set = True
    
    for var in env_vars:
        value = os.getenv(var)
        if value:
            print(f"✅ {var}: {value[:20]}...")
        else:
            print(f"❌ {var}: NOT SET")
            all_set = False
    
    return all_set

def test_supabase():
    print("\n🗄️  SUPABASE CONNECTION TEST")
    print("-" * 30)
    
    try:
        sys.path.append('.')
        from src.database.supabase_client import SupabaseClient
        
        print("✅ SupabaseClient import successful")
        
        db = SupabaseClient()
        print("✅ SupabaseClient initialized")
        
        result = db.test_connection()
        print(f"✅ Connection test: {result}")
        
        if result:
            stats = db.get_statistics()
            print(f"✅ Stats: {stats}")
            return True
        else:
            print("❌ Connection failed")
            return False
            
    except Exception as e:
        print(f"❌ Supabase test failed: {e}")
        return False

def test_streamlit_command():
    print("\n🚀 STREAMLIT COMMAND TEST")
    print("-" * 30)
    
    # Set test port
    test_port = "8501"
    os.environ['PORT'] = test_port
    
    # Build command
    cmd = [
        'streamlit', 'run', 'src/gui/streamlit_app.py',
        f'--server.port={test_port}',
        '--server.address=0.0.0.0',
        '--server.headless=true',
        '--server.enableCORS=false',
        '--server.enableXsrfProtection=false'
    ]
    
    print(f"Command: {' '.join(cmd)}")
    
    try:
        # Test if streamlit command is valid (don't actually run)
        result = subprocess.run(['streamlit', '--help'], 
                              capture_output=True, text=True, timeout=5)
        if result.returncode == 0:
            print("✅ Streamlit command available")
            print(f"✅ Would start on: http://0.0.0.0:{test_port}")
            return True
        else:
            print("❌ Streamlit command failed")
            return False
    except Exception as e:
        print(f"❌ Streamlit test failed: {e}")
        return False

def main():
    print("🔬 RAILWAY DEPLOYMENT LOCAL TEST")
    print("=" * 50)
    
    # Test environment
    env_ok = test_environment()
    
    # Test Supabase
    supabase_ok = test_supabase()
    
    # Test Streamlit
    streamlit_ok = test_streamlit_command()
    
    print("\n📊 TEST SUMMARY")
    print("=" * 20)
    print(f"Environment: {'✅ PASS' if env_ok else '❌ FAIL'}")
    print(f"Supabase: {'✅ PASS' if supabase_ok else '❌ FAIL'}")
    print(f"Streamlit: {'✅ PASS' if streamlit_ok else '❌ FAIL'}")
    
    if env_ok and supabase_ok and streamlit_ok:
        print("\n🎉 ALL TESTS PASSED - Ready for Railway deployment!")
        return True
    else:
        print("\n❌ TESTS FAILED - Fix issues before Railway deployment")
        return False

if __name__ == "__main__":
    success = main()
    sys.exit(0 if success else 1)