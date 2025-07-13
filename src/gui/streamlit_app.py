import streamlit as st
import pandas as pd
import plotly.express as px
import plotly.graph_objects as go
from datetime import datetime, timedelta
import json
import uuid
from typing import List, Dict, Any, Optional

import sys
import os
from dotenv import load_dotenv

# Load environment variables for Railway/cloud deployment
try:
    load_dotenv('tender.env')  # For local development
except:
    pass  # Railway doesn't have tender.env, uses system environment

# Also try loading from system environment (Railway uses this)
load_dotenv()

sys.path.append(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))

from src.database.supabase_client import SupabaseClient
from src.database.models import Source, Tender, ScrapingLog
from src.scrapers.sam_gov_scraper import SAMGovScraper
from src.scrapers.ted_scraper import TEDScraper
from src.utils.config import Config
from src.utils.logging import setup_logging, ScrapingLogger

# Nastavi logging
logger = setup_logging()

# Nastavitve strani
st.set_page_config(
    page_title="Tender Scraper Dashboard",
    page_icon="📊",
    layout="wide",
    initial_sidebar_state="expanded"
)

# Inicializacija Supabase klienta
@st.cache_resource
def get_db_client():
    try:
        # Debug environment variables
        supabase_url = os.getenv("SUPABASE_URL")
        supabase_key = os.getenv("SUPABASE_KEY")
        
        if not supabase_url:
            st.error("❌ SUPABASE_URL environment variable not set")
            return None
        if not supabase_key:
            st.error("❌ SUPABASE_KEY environment variable not set")
            return None
            
        st.info(f"🔗 Connecting to Supabase: {supabase_url[:20]}...")
        
        return SupabaseClient()
    except Exception as e:
        st.error(f"❌ Database connection failed: {e}")
        st.error(f"Error type: {type(e).__name__}")
        
        # Show environment debug info
        with st.expander("🔍 Environment Debug Info"):
            st.write("Environment variables status:")
            env_vars = ['SUPABASE_URL', 'SUPABASE_KEY', 'SAM_GOV_API_KEY', 'TED_API_KEY']
            for var in env_vars:
                value = os.getenv(var)
                st.write(f"- {var}: {'✅ Set' if value else '❌ Not Set'}")
        
        return None

# Health check for Railway deployment
def add_health_endpoint():
    """Add health check endpoint that Railway can ping"""
    try:
        # Add health status in sidebar
        st.sidebar.markdown("---")
        st.sidebar.markdown("### 🏥 System Health")
        
        # Show current time for Railway health monitoring
        current_time = datetime.now().strftime('%H:%M:%S')
        st.sidebar.success(f"🟢 System Online: {current_time}")
        
        # Check database connection
        try:
            db = get_db_client()
            if db and db.test_connection():
                st.sidebar.success("🟢 Database: Connected")
            else:
                st.sidebar.error("🔴 Database: Disconnected")
        except Exception as e:
            st.sidebar.error(f"🔴 Database: {str(e)[:50]}...")
            
        # Check environment variables
        required_vars = ['SUPABASE_URL', 'SUPABASE_KEY', 'SAM_GOV_API_KEY']
        missing_vars = [var for var in required_vars if not os.getenv(var)]
        
        if not missing_vars:
            st.sidebar.success("🟢 Environment: OK")
        else:
            st.sidebar.error(f"🔴 Missing: {', '.join(missing_vars)}")
        
        # Railway deployment info
        port = os.getenv('PORT', 'Not Set')
        railway_env = os.getenv('RAILWAY_ENVIRONMENT', 'local')
        st.sidebar.info(f"🚂 Railway Environment: {railway_env}")
        st.sidebar.info(f"🔌 Port: {port}")
            
    except Exception as e:
        st.sidebar.error(f"Health check error: {e}")

# Glavna funkcija
def main():
    st.title("📊 Tender Scraper Dashboard")
    st.markdown("---")
    
    # DODAJ HEALTH CHECK ZA RAILWAY
    add_health_endpoint()
    
    # Preveri povezavo z bazo
    db = get_db_client()
    if not db:
        st.error("Cannot connect to database. Please check your configuration.")
        return
    
    # Sidebar za navigacijo
    st.sidebar.title("Navigation")
    page = st.sidebar.selectbox(
        "Choose a page",
        ["Dashboard", "Sources", "Tenders", "Scraping Logs", "Settings"]
    )
    
    if page == "Dashboard":
        show_dashboard(db)
    elif page == "Sources":
        show_sources(db)
    elif page == "Tenders":
        show_tenders(db)
    elif page == "Scraping Logs":
        show_scraping_logs(db)
    elif page == "Settings":
        show_settings(db)

def show_dashboard(db: SupabaseClient):
    """Prikaži glavno ploščo"""
    st.header("Dashboard Overview")
    
    # Statistike
    stats = db.get_statistics()
    
    col1, col2, col3, col4 = st.columns(4)
    
    with col1:
        st.metric("Total Sources", stats.get("sources_count", 0))
    
    with col2:
        st.metric("Total Tenders", stats.get("tenders_count", 0))
    
    with col3:
        st.metric("Active Tenders", stats.get("active_tenders", 0))
    
    with col4:
        latest_scraping = stats.get("latest_scraping")
        if latest_scraping:
            last_run = datetime.fromisoformat(latest_scraping["started_at"].replace('Z', '+00:00'))
            time_diff = datetime.now() - last_run.replace(tzinfo=None)
            st.metric("Last Scraping", f"{time_diff.days}d {time_diff.seconds//3600}h ago")
        else:
            st.metric("Last Scraping", "Never")
    
    # Grafi
    st.subheader("Recent Activity")
    
    # Pridobi zadnjih 30 dni logov
    logs = db.get_scraping_logs(limit=100)
    
    if logs:
        # Pripravi podatke za graf
        df_logs = pd.DataFrame([
            {
                "Date": log.started_at.date() if log.started_at else None,
                "Records Found": log.records_found or 0,
                "Records New": log.records_new or 0,
                "Status": log.status
            }
            for log in logs
            if log.started_at
        ])
        
        if not df_logs.empty:
            # Graf scraping aktivnosti
            fig = px.bar(
                df_logs.groupby("Date").sum().reset_index(),
                x="Date",
                y=["Records Found", "Records New"],
                title="Daily Scraping Activity"
            )
            st.plotly_chart(fig, use_container_width=True)
    
    # Gumb za manual scraping
    st.subheader("Manual Actions")
    
    col1, col2 = st.columns(2)
    
    with col1:
        if st.button("🔄 Run All Scrapers", type="primary"):
            run_all_scrapers(db)
    
    with col2:
        if st.button("🧹 Clean Old Data"):
            clean_old_data(db)

def show_sources(db: SupabaseClient):
    """Prikaži upravljanje virov"""
    st.header("Source Management")
    
    tab1, tab2 = st.tabs(["View Sources", "Add Source"])
    
    with tab1:
        sources = db.get_sources(active_only=False)
        
        if sources:
            # Prikaži tabelo virov
            sources_data = []
            for source in sources:
                sources_data.append({
                    "ID": str(source.id),
                    "Name": source.name,
                    "Type": source.source_type,
                    "URL": source.base_url,
                    "Active": "✅" if source.is_active else "❌",
                    "Created": source.created_at.strftime("%Y-%m-%d") if source.created_at else ""
                })
            
            df = pd.DataFrame(sources_data)
            st.dataframe(df, use_container_width=True)
            
            # Možnost testiranja virov
            st.subheader("Test Sources")
            
            for source in sources:
                if source.is_active:
                    col1, col2, col3 = st.columns([3, 1, 1])
                    
                    with col1:
                        st.write(f"**{source.name}** ({source.source_type})")
                    
                    with col2:
                        if st.button(f"Test", key=f"test_{source.id}"):
                            test_source(db, source)
                    
                    with col3:
                        if st.button(f"Scrape", key=f"scrape_{source.id}"):
                            scrape_source(db, source)
        else:
            st.info("No sources found. Add a source to get started.")
    
    with tab2:
        add_source_form(db)

def add_source_form(db: SupabaseClient):
    """Forma za dodajanje novega vira"""
    st.subheader("Add New Source")
    
    with st.form("add_source"):
        name = st.text_input("Source Name", help="Display name for the source")
        
        source_type = st.selectbox(
            "Source Type",
            ["sam_gov", "ted", "custom"],
            help="Choose the type of source"
        )
        
        base_url = st.text_input(
            "Base URL",
            help="Main website URL"
        )
        
        api_endpoint = st.text_input(
            "API Endpoint",
            help="API endpoint URL (optional)"
        )
        
        # Konfiguracija odvisno od tipa
        st.subheader("Configuration")
        
        config = {}
        
        if source_type == "sam_gov":
            api_key = st.text_input(
                "SAM.gov API Key",
                type="password",
                help="Get your API key from sam.gov"
            )
            if api_key:
                config["api_key"] = api_key
        
        elif source_type == "ted":
            st.info("TED scraper uses public API, no configuration needed")
        
        elif source_type == "custom":
            st.text_area(
                "Custom Configuration (JSON)",
                help="Enter custom configuration as JSON"
            )
        
        submitted = st.form_submit_button("Add Source")
        
        if submitted:
            if name and base_url and source_type:
                try:
                    new_source = Source(
                        name=name,
                        base_url=base_url,
                        api_endpoint=api_endpoint if api_endpoint else None,
                        source_type=source_type,
                        config=config
                    )
                    
                    created_source = db.create_source(new_source)
                    
                    if created_source:
                        st.success(f"Source '{name}' added successfully!")
                        st.rerun()
                    else:
                        st.error("Failed to create source")
                        
                except Exception as e:
                    st.error(f"Error creating source: {e}")
            else:
                st.error("Please fill in all required fields")

def show_tenders(db: SupabaseClient):
    """Prikaži razpise"""
    st.header("Tenders")
    
    # Filtri
    col1, col2, col3 = st.columns(3)
    
    with col1:
        sources = db.get_sources()
        source_options = {source.name: source.id for source in sources}
        source_options["All Sources"] = None
        
        selected_source = st.selectbox(
            "Filter by Source",
            options=list(source_options.keys()),
            index=0
        )
    
    with col2:
        status_filter = st.selectbox(
            "Filter by Status",
            ["All", "active", "expired", "cancelled"],
            index=0
        )
    
    with col3:
        limit = st.number_input(
            "Number of records",
            min_value=10,
            max_value=1000,
            value=100,
            step=10
        )
    
    # Pridobi razpise
    source_id = source_options[selected_source] if selected_source != "All Sources" else None
    status = status_filter if status_filter != "All" else None
    
    tenders = db.get_tenders(
        source_id=source_id,
        status=status,
        limit=limit
    )
    
    if tenders:
        # Prikaži tabelo
        tenders_data = []
        for tender in tenders:
            tenders_data.append({
                "Title": tender.title[:50] + "..." if len(tender.title) > 50 else tender.title,
                "Authority": tender.contracting_authority or "N/A",
                "Value": f"{tender.estimated_value:.2f} {tender.currency}" if tender.estimated_value else "N/A",
                "Deadline": tender.deadline.strftime("%Y-%m-%d") if tender.deadline else "N/A",
                "Status": tender.status,
                "URL": tender.tender_url
            })
        
        df = pd.DataFrame(tenders_data)
        st.dataframe(df, use_container_width=True)
        
        # Statistike
        st.subheader("Statistics")
        
        col1, col2 = st.columns(2)
        
        with col1:
            # Graf po valutah
            currency_counts = {}
            for tender in tenders:
                currency = tender.currency or "Unknown"
                currency_counts[currency] = currency_counts.get(currency, 0) + 1
            
            if currency_counts:
                fig = px.pie(
                    values=list(currency_counts.values()),
                    names=list(currency_counts.keys()),
                    title="Tenders by Currency"
                )
                st.plotly_chart(fig, use_container_width=True)
        
        with col2:
            # Graf po statusu
            status_counts = {}
            for tender in tenders:
                status = tender.status or "Unknown"
                status_counts[status] = status_counts.get(status, 0) + 1
            
            if status_counts:
                fig = px.bar(
                    x=list(status_counts.keys()),
                    y=list(status_counts.values()),
                    title="Tenders by Status"
                )
                st.plotly_chart(fig, use_container_width=True)
    
    else:
        st.info("No tenders found with the selected filters.")

def show_scraping_logs(db: SupabaseClient):
    """Prikaži logove scraping operacij"""
    st.header("Scraping Logs")
    
    # Filtri
    col1, col2 = st.columns(2)
    
    with col1:
        sources = db.get_sources()
        source_options = {source.name: source.id for source in sources}
        source_options["All Sources"] = None
        
        selected_source = st.selectbox(
            "Filter by Source",
            options=list(source_options.keys()),
            index=0,
            key="log_source_filter"
        )
    
    with col2:
        limit = st.number_input(
            "Number of records",
            min_value=10,
            max_value=500,
            value=50,
            step=10,
            key="log_limit"
        )
    
    # Pridobi logove
    source_id = source_options[selected_source] if selected_source != "All Sources" else None
    
    logs = db.get_scraping_logs(
        source_id=source_id,
        limit=limit
    )
    
    if logs:
        # Prikaži tabelo
        logs_data = []
        for log in logs:
            duration = "N/A"
            if log.started_at and log.completed_at:
                duration = str(log.completed_at - log.started_at)
            
            logs_data.append({
                "Started": log.started_at.strftime("%Y-%m-%d %H:%M:%S") if log.started_at else "N/A",
                "Status": log.status,
                "Found": log.records_found or 0,
                "New": log.records_new or 0,
                "Updated": log.records_updated or 0,
                "Duration": duration,
                "Error": log.error_message[:50] + "..." if log.error_message and len(log.error_message) > 50 else log.error_message or ""
            })
        
        df = pd.DataFrame(logs_data)
        st.dataframe(df, use_container_width=True)
        
        # Graf uspešnosti
        success_counts = {"completed": 0, "failed": 0, "running": 0}
        for log in logs:
            success_counts[log.status] = success_counts.get(log.status, 0) + 1
        
        fig = px.pie(
            values=list(success_counts.values()),
            names=list(success_counts.keys()),
            title="Scraping Success Rate"
        )
        st.plotly_chart(fig, use_container_width=True)
    
    else:
        st.info("No scraping logs found.")

def show_settings(db: SupabaseClient):
    """Prikaži nastavitve"""
    st.header("Settings")
    
    tab1, tab2 = st.tabs(["Environment Variables", "Database"])
    
    with tab1:
        st.subheader("Current Configuration")
        
        # Prikaži trenutne nastavitve (brez občutljivih podatkov)
        config_info = {
            "SUPABASE_URL": "✅ Set" if Config.SUPABASE_URL else "❌ Not Set",
            "SUPABASE_KEY": "✅ Set" if Config.SUPABASE_KEY else "❌ Not Set",
            "SAM_GOV_API_KEY": "✅ Set" if Config.SAM_GOV_API_KEY else "❌ Not Set",
            "TED_API_KEY": "✅ Set" if Config.TED_API_KEY else "❌ Not Set",
            "LOG_LEVEL": Config.LOG_LEVEL,
            "DEFAULT_LIMIT": Config.DEFAULT_LIMIT,
            "MAX_RETRIES": Config.MAX_RETRIES,
            "REQUEST_TIMEOUT": Config.REQUEST_TIMEOUT
        }
        
        for key, value in config_info.items():
            st.write(f"**{key}**: {value}")
    
    with tab2:
        st.subheader("Database Connection")
        
        if st.button("Test Database Connection"):
            if db.test_connection():
                st.success("Database connection successful!")
            else:
                st.error("Database connection failed!")
        
        st.subheader("Database Statistics")
        stats = db.get_statistics()
        
        for key, value in stats.items():
            if key != "latest_scraping":
                st.write(f"**{key}**: {value}")

def test_source(db: SupabaseClient, source: Source):
    """Testiraj povezavo z virom"""
    with st.spinner(f"Testing {source.name}..."):
        try:
            if source.source_type == "sam_gov":
                scraper = SAMGovScraper(str(source.id), source.base_url, source.config)
            elif source.source_type == "ted":
                scraper = TEDScraper(str(source.id), source.base_url, source.config)
            else:
                st.error("Custom sources not yet supported for testing")
                return
            
            if scraper.test_connection():
                st.success(f"✅ {source.name} connection successful!")
            else:
                st.error(f"❌ {source.name} connection failed!")
            
            scraper.close()
            
        except Exception as e:
            st.error(f"Error testing {source.name}: {e}")

def scrape_source(db: SupabaseClient, source: Source):
    """Izvedi scraping za posamezen vir"""
    with st.spinner(f"Scraping {source.name}..."):
        try:
            # Kreiraj scraping log
            log = db.create_scraping_log(source.id)
            
            if not log:
                st.error("Failed to create scraping log")
                return
            
            # Kreiraj scraper
            if source.source_type == "sam_gov":
                scraper = SAMGovScraper(str(source.id), source.base_url, source.config)
            elif source.source_type == "ted":
                scraper = TEDScraper(str(source.id), source.base_url, source.config)
            else:
                st.error("Custom sources not yet supported")
                return
            
            # Izvedi scraping
            result = scraper.scrape(limit=50)  # Omejimo na 50 za GUI
            
            # Shrani rezultate
            records_new = 0
            records_updated = 0
            
            for tender_data in result.tenders:
                tender = db.upsert_tender(tender_data, source.id)
                if tender:
                    records_new += 1
            
            # Posodobi log
            db.update_scraping_log(log.id, {
                "status": "completed" if result.success else "failed",
                "records_found": result.records_found,
                "records_new": records_new,
                "records_updated": records_updated,
                "error_message": result.error_message
            })
            
            if result.success:
                st.success(f"✅ Scraping completed! Found {result.records_found} records, added {records_new} new.")
            else:
                st.error(f"❌ Scraping failed: {result.error_message}")
            
            scraper.close()
            
        except Exception as e:
            st.error(f"Error scraping {source.name}: {e}")

def run_all_scrapers(db: SupabaseClient):
    """Izvedi scraping za vse aktivne vire"""
    sources = db.get_sources(active_only=True)
    
    if not sources:
        st.warning("No active sources found")
        return
    
    progress_bar = st.progress(0)
    status_text = st.empty()
    
    for i, source in enumerate(sources):
        status_text.text(f"Scraping {source.name}...")
        progress_bar.progress((i + 1) / len(sources))
        
        scrape_source(db, source)
    
    status_text.text("All scrapers completed!")
    st.success("All scrapers have been executed.")

def clean_old_data(db: SupabaseClient):
    """Počisti stare podatke"""
    st.info("Data cleaning functionality would be implemented here")

if __name__ == "__main__":
    main()