#!/usr/bin/env python3
"""
Test script to verify Railway environment variables are complete
"""

import os
import sys
from dotenv import load_dotenv

# Load environment variables
try:
    load_dotenv('tender.env')
    print("✅ Loaded tender.env file")
except:
    print("ℹ️  No tender.env file (Railway uses system environment)")

print("\n🔍 RAILWAY ENVIRONMENT VARIABLES TEST")
print("=" * 50)

# Expected values from local environment
expected_values = {
    'SUPABASE_URL': 'https://iiuvcxvwzyottissoxks.supabase.co',
    'SUPABASE_KEY': 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImlpdXZjeHZ3enlvdHRpc3NveGtzIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTA4NjE5NTksImV4cCI6MjA2NjQzNzk1OX0.-iPqLXnpm0O3gAVhqyAGY4bp0cx2qWxvKdlgcCv7avY',
    'SAM_GOV_API_KEY': 'USrXxDb0vQSWFDByZnzLWaDXW2ENP0fA7vvc0oI2',
    'TED_API_KEY': '53d4e768c7f54a749c9f1fac197389c1'
}

print("🔍 Checking critical environment variables:")
for var, expected in expected_values.items():
    actual = os.getenv(var)
    if actual:
        if actual == expected:
            print(f"✅ {var}: MATCH ({len(actual)} chars)")
        else:
            print(f"❌ {var}: MISMATCH")
            print(f"   Expected length: {len(expected)}")
            print(f"   Actual length: {len(actual)}")
            print(f"   Expected starts with: {expected[:20]}...")
            print(f"   Actual starts with: {actual[:20]}...")
    else:
        print(f"❌ {var}: NOT SET")

print("\n🔍 Raw environment variable values:")
for var in expected_values.keys():
    value = os.getenv(var)
    if value:
        print(f"{var}={value}")
    else:
        print(f"{var}=NOT_SET")

print("\n🎯 TEST COMPLETE")

def main():
    """Main function for Railway"""
    print("🚀 Environment test completed")
    return True

if __name__ == "__main__":
    main()