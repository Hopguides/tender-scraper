#!/usr/bin/env python3
"""
Preprost tool za pregledovanje razpisov
Uporaba: python3 tender_viewer.py
"""

import sys
import os
from datetime import datetime, timedelta
from dotenv import load_dotenv

# Load environment
load_dotenv('tender.env')

# Add src to path
sys.path.append(os.path.dirname(os.path.abspath(__file__)))

try:
    from src.database.supabase_client import SupabaseClient
    from src.scrapers.sam_gov_scraper import SAMGovScraper
    from src.scrapers.ted_scraper import TEDScraper
except ImportError as e:
    print(f"❌ Import error: {e}")
    print("Make sure you're in the tender-scraper directory and src/ exists")
    sys.exit(1)


def print_divider(text=""):
    """Print divider line"""
    if text:
        print(f"\n{'='*20} {text} {'='*20}")
    else:
        print("-" * 60)


def view_database():
    """View existing tenders in database"""
    try:
        db = SupabaseClient()
        print("🗄️  Database Connection: ✅ OK")
        
        # Get statistics
        stats = db.get_statistics()
        print(f"📊 Sources: {stats.get('sources_count', 0)}")
        print(f"📊 Total Tenders: {stats.get('tenders_count', 0)}")
        print(f"📊 Active Tenders: {stats.get('active_tenders', 0)}")
        
        # Get recent tenders
        response = db.client.table('tenders').select('*').order('publication_date', desc=True).limit(5).execute()
        tenders = response.data
        
        if tenders:
            print_divider("RECENT TENDERS (TOP 5)")
            for i, tender in enumerate(tenders, 1):
                print(f"\n{i}. {tender.get('title', 'No Title')[:80]}...")
                print(f"   📅 Published: {tender.get('publication_date', 'Unknown')}")
                print(f"   🏢 Authority: {tender.get('contracting_authority', 'Unknown')}")
                print(f"   💰 Value: {tender.get('estimated_value', 'Unknown')} {tender.get('currency', '')}")
                print(f"   🔗 URL: {tender.get('tender_url', 'No URL')}")
        else:
            print("📭 No tenders found in database")
            
    except Exception as e:
        print(f"❌ Database error: {e}")


def test_sam_gov():
    """Test SAM.gov scraper"""
    try:
        print("🇺🇸 Testing SAM.gov scraper...")
        
        api_key = os.getenv('SAM_GOV_API_KEY')
        if not api_key:
            print("❌ SAM_GOV_API_KEY not found in environment")
            return
        
        config = {
            'api_key': api_key,
            'days_back': 1
        }
        
        scraper = SAMGovScraper('test', 'https://sam.gov', config)
        
        # Test connection
        print("   Testing connection...", end=" ")
        if scraper.test_connection():
            print("✅ OK")
        else:
            print("❌ FAILED")
            return
        
        # Try to scrape 3 records
        print("   Scraping 3 records...", end=" ")
        result = scraper.scrape(limit=3)
        
        if result.success:
            print(f"✅ Found {result.records_found} records, processed {len(result.tenders)}")
            
            if result.tenders:
                print_divider("SAM.GOV SAMPLE TENDERS")
                for i, tender in enumerate(result.tenders[:3], 1):
                    print(f"\n{i}. {tender.title[:80]}...")
                    print(f"   📅 Published: {tender.publication_date}")
                    print(f"   ⏰ Deadline: {tender.deadline}")
                    print(f"   🏢 Authority: {tender.contracting_authority}")
                    print(f"   💰 Value: {tender.estimated_value} {tender.currency}")
                    print(f"   🔗 URL: {tender.tender_url}")
        else:
            print(f"❌ FAILED: {result.error_message}")
            
    except Exception as e:
        print(f"❌ SAM.gov error: {e}")


def test_ted():
    """Test TED scraper"""
    try:
        print("🇪🇺 Testing TED scraper...")
        
        api_key = os.getenv('TED_API_KEY')
        config = {'api_key': api_key} if api_key else {}
        
        scraper = TEDScraper('test', 'https://ted.europa.eu', config)
        
        # Test connection
        print("   Testing connection...", end=" ")
        if scraper.test_connection():
            print("✅ OK")
        else:
            print("❌ FAILED")
            return
        
        # Try to scrape 3 records
        print("   Scraping 3 records...", end=" ")
        result = scraper.scrape(limit=3)
        
        if result.success:
            print(f"✅ Found {result.records_found} records, processed {len(result.tenders)}")
            
            if result.tenders:
                print_divider("TED SAMPLE TENDERS")
                for i, tender in enumerate(result.tenders[:3], 1):
                    print(f"\n{i}. {tender.title[:80]}...")
                    print(f"   📅 Published: {tender.publication_date}")
                    print(f"   ⏰ Deadline: {tender.deadline}")
                    print(f"   🏢 Authority: {tender.contracting_authority}")
                    print(f"   💰 Value: {tender.estimated_value} {tender.currency}")
                    print(f"   🔗 URL: {tender.tender_url}")
        else:
            print(f"❌ FAILED: {result.error_message}")
            
    except Exception as e:
        print(f"❌ TED error: {e}")


def show_menu():
    """Show main menu"""
    print("\n" + "="*60)
    print("🔍 TENDER VIEWER - Simple Tender Review Tool")
    print("="*60)
    print("1. 📊 View Database (existing tenders)")
    print("2. 🇺🇸 Test SAM.gov (live scraping)")
    print("3. 🇪🇺 Test TED (live scraping)")
    print("4. 🔄 Test All")
    print("5. ❌ Exit")
    print("-" * 60)


def main():
    """Main program loop"""
    while True:
        show_menu()
        
        try:
            choice = input("Choose option (1-5): ").strip()
            
            if choice == '1':
                print_divider("DATABASE VIEW")
                view_database()
                
            elif choice == '2':
                print_divider("SAM.GOV TEST")
                test_sam_gov()
                
            elif choice == '3':
                print_divider("TED TEST")
                test_ted()
                
            elif choice == '4':
                print_divider("TESTING ALL")
                view_database()
                test_sam_gov()
                test_ted()
                
            elif choice == '5':
                print("\n👋 Goodbye!")
                break
                
            else:
                print("❌ Invalid choice. Please choose 1-5.")
                
        except KeyboardInterrupt:
            print("\n\n👋 Goodbye!")
            break
        except Exception as e:
            print(f"❌ Error: {e}")
        
        input("\nPress Enter to continue...")


if __name__ == "__main__":
    main()