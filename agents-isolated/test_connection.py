#!/usr/bin/env python3
"""
Test connection to new Supabase agents project
"""

import os
import requests
import json
from dotenv import load_dotenv

# Load environment variables
load_dotenv('.env')

SUPABASE_URL = os.getenv('SUPABASE_URL')
SERVICE_ROLE_KEY = os.getenv('SUPABASE_SERVICE_ROLE_KEY')
ANON_KEY = os.getenv('SUPABASE_ANON_KEY')

def test_connection():
    """Test basic connection to Supabase"""
    print("🔍 Testing Supabase Agent Project Connection...")
    print(f"URL: {SUPABASE_URL}")
    print(f"Service Role Key: {'*' * 20}...{SERVICE_ROLE_KEY[-10:] if SERVICE_ROLE_KEY else 'NOT SET'}")
    
    if not SUPABASE_URL or not SERVICE_ROLE_KEY:
        print("❌ Missing environment variables!")
        return False
    
    try:
        # Test basic API connection
        headers = {
            'apikey': SERVICE_ROLE_KEY,
            'Authorization': f'Bearer {SERVICE_ROLE_KEY}',
            'Content-Type': 'application/json'
        }
        
        # Try to access the REST API root
        response = requests.get(f"{SUPABASE_URL}/rest/v1/", headers=headers)
        
        if response.status_code == 200:
            print("✅ Successfully connected to Supabase API!")
            return True
        else:
            print(f"❌ API connection failed: {response.status_code} - {response.text}")
            return False
            
    except Exception as e:
        print(f"❌ Connection test failed: {e}")
        return False

def check_tables():
    """Check if our tables exist"""
    print("\n📋 Checking for agent tables...")
    
    headers = {
        'apikey': SERVICE_ROLE_KEY,
        'Authorization': f'Bearer {SERVICE_ROLE_KEY}',
        'Content-Type': 'application/json'
    }
    
    tables_to_check = [
        'sql_knowledge_embeddings',
        'functions_knowledge_embeddings', 
        'agent_conversations'
    ]
    
    for table in tables_to_check:
        try:
            response = requests.get(
                f"{SUPABASE_URL}/rest/v1/{table}?limit=1", 
                headers=headers
            )
            
            if response.status_code == 200:
                print(f"✅ Table '{table}' exists and is accessible")
            elif response.status_code == 404:
                print(f"❌ Table '{table}' does not exist")
            else:
                print(f"⚠️ Table '{table}' check failed: {response.status_code}")
                
        except Exception as e:
            print(f"❌ Error checking table '{table}': {e}")

def run_migration_sql():
    """Execute the migration SQL"""
    print("\n🚀 Running migration SQL...")
    
    # Read the migration file
    migration_path = "supabase/migrations/20250819000001_setup_agents_knowledge_base.sql"
    
    if not os.path.exists(migration_path):
        print(f"❌ Migration file not found: {migration_path}")
        return False
    
    with open(migration_path, 'r') as f:
        sql_content = f.read()
    
    print(f"📝 Migration file loaded ({len(sql_content)} characters)")
    
    # For now, just show that we would run it
    print("📋 Migration contains:")
    lines = sql_content.split('\n')
    create_statements = [line for line in lines if line.strip().upper().startswith('CREATE')]
    for stmt in create_statements[:10]:  # Show first 10 CREATE statements
        print(f"  - {stmt.strip()}")
    
    print(f"\n💡 To apply this migration:")
    print(f"   1. Go to Supabase Dashboard: {SUPABASE_URL.replace('https://', 'https://supabase.com/dashboard/project/')}/sql")
    print(f"   2. Copy-paste the SQL from: {migration_path}")
    print(f"   3. Click 'Run' to execute")
    print(f"   4. Or use: supabase db push (if CLI is properly linked)")
    
    return True

if __name__ == "__main__":
    print("🤖 Supabase Agents Project Setup Test")
    print("=" * 50)
    
    # Test 1: Basic connection
    connection_ok = test_connection()
    
    if connection_ok:
        # Test 2: Check tables
        check_tables()
        
        # Test 3: Show migration info
        run_migration_sql()
        
        print("\n✅ Setup test completed!")
        print("Next steps:")
        print("1. Apply the migration SQL in Supabase Dashboard")
        print("2. Create Edge Functions for agents")
        print("3. Set up knowledge base ingestion pipeline")
    else:
        print("\n❌ Setup test failed!")
        print("Check your .env file and API keys")