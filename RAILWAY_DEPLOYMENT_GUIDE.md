# 🚂 Railway Deployment Guide - Kritične Informacije

**⚠️ OBVEZNO PREBRATI PRED VSAKIM RAILWAY DEPLOYMENT-om ⚠️**

Ta dokument rešuje **vse trenutne težave** z Railway deployment-om in zagotavlja uspešno namestitev Tender Scraper aplikacije.

---

## 🎯 TRENUTNI PROBLEM IN REŠITEV

### ❌ **Težave, ki jih imamo:**
1. **Docker permissions** - `chmod: Operation not permitted`
2. **Supabase proxy error** - `unexpected keyword argument 'proxy'`
3. **Environment variables** - Okrnjen/manjkajoči dostop
4. **Health check failures** - Service unavailable
5. **Port configuration** - Nepravilno binding

### ✅ **Rešitve implementirane:**
1. **Odstranjen `chmod`** - Uporaba direktnih shell ukazov
2. **Supabase 2.7.0** - Posodobljena verzija z Railway kompatibilnostjo
3. **Robust env loading** - Safe fallback za system env
4. **Poenostavljen health check** - Brez custom health endpoint
5. **Pravilno port binding** - `0.0.0.0:$PORT`

---

## 🔧 RAILWAY DEPLOYMENT BEST PRACTICES

### 1. **Docker Configuration**

#### ✅ **Pravilno:**
```dockerfile
# Use system user permissions
USER scraper

# Bind to all interfaces with Railway port
CMD ["streamlit", "run", "app.py", "--server.port=$PORT", "--server.address=0.0.0.0"]
```

#### ❌ **Napačno:**
```dockerfile
# Avoid chmod in Railway
RUN chmod +x script.sh
CMD ["./script.sh"]

# Don't bind to localhost
CMD ["streamlit", "run", "app.py", "--server.port=8501", "--server.address=127.0.0.1"]
```

### 2. **Environment Variables**

#### ✅ **Railway Pattern:**
```python
# Safe environment loading
try:
    load_dotenv('local.env')  # For local development
except:
    pass  # Railway uses system environment

# Access variables
database_url = os.getenv('DATABASE_URL')
```

#### ❌ **Problematičen pristop:**
```python
# Ne zahtevaj lokalne .env datoteke
load_dotenv('required.env')  # Fails on Railway

# Ne hardcodiraj vrednosti
DATABASE_URL = "hardcoded_value"
```

### 3. **Port Configuration**

#### ✅ **Railway Način:**
```python
# Railway provides PORT automatically
port = int(os.getenv('PORT', 8000))
app.run(host='0.0.0.0', port=port)
```

#### ❌ **Problematičen pristop:**
```python
# Ne uporabi fiksnih portov
app.run(host='localhost', port=8501)  # Fails on Railway
```

### 4. **Health Checks**

#### ✅ **Enostavno:**
```python
# Railway preverja osnovni HTTP response
@app.route('/health')
def health():
    return {'status': 'healthy'}, 200
```

#### ❌ **Preveč zapleteno:**
```python
# Ne kompliciraj health check-ov
@app.route('/health')
def health():
    # Complex database checks, external API calls
    return complex_health_check()
```

---

## 🚀 RAILWAY DEPLOYMENT CHECKLIST

### Pre-Deployment:
- [ ] **Environment Variables** nastavljene v Railway dashboard
- [ ] **Dockerfile** uporablja `0.0.0.0:$PORT`
- [ ] **No chmod** dependencies v Docker build
- [ ] **Requirements.txt** posodobljen z Railway-compatible verzijami
- [ ] **Git repository** pushen z najnovejšimi spremembami

### Railway Configuration:
- [ ] **Custom Domain** (opcijsko) - max 1 na Trial plan
- [ ] **Environment Variables** - vse potrebne vrednosti
- [ ] **Build Configuration** - pravilna Dockerfile path
- [ ] **Auto-deploy** omogočen za GitHub integration

### Post-Deployment:
- [ ] **Logs** preverjeni v Railway dashboard
- [ ] **Health Check** uspešen (200 status)
- [ ] **Public URL** deluje
- [ ] **Database povezava** uspešna

---

## 🔍 DEBUGGING RAILWAY ISSUES

### 1. **Build Failures**
```bash
# Check build logs in Railway dashboard
# Common issues:
- Missing dependencies in requirements.txt
- Dockerfile syntax errors
- Path issues with COPY commands
```

### 2. **Environment Variable Issues**
```bash
# Debug environment loading
python -c "import os; print(os.getenv('CRITICAL_VAR', 'NOT_SET'))"

# Check Railway dashboard Variables tab
# Ensure no truncated values
```

### 3. **Port Binding Issues**
```bash
# Railway requires binding to 0.0.0.0:$PORT
# Check if application listens on correct interface
netstat -tlnp | grep :$PORT
```

### 4. **Health Check Failures**
```bash
# Railway expects 200 status from /health endpoint
# Check if service responds to health checks
curl -f http://localhost:$PORT/health
```

---

## 📊 RAILWAY PLATFORM SPECIFICS

### **Automatic Features:**
- ✅ **SSL Certificates** - Automatic Let's Encrypt
- ✅ **Auto-scaling** - Vertical scaling based on usage
- ✅ **GitHub Integration** - Auto-deploy on push
- ✅ **Log Aggregation** - Centralized logging
- ✅ **Environment Management** - Production/staging separation

### **Platform Limitations:**
- ❌ **Trial Plan** - 1 custom domain, limited resources
- ❌ **Build Time** - 10-minute timeout
- ❌ **File Permissions** - Restricted chmod operations
- ❌ **Health Check** - 5-minute timeout (300s)

### **Resource Limits:**
- **CPU**: Auto-scaling based on plan
- **Memory**: Auto-scaling based on plan
- **Storage**: Ephemeral (use databases for persistence)
- **Network**: Unlimited bandwidth on paid plans

---

## 🛠️ COMMON RAILWAY ERROR PATTERNS

### **Error: "service unavailable"**
```bash
# Cause: Health check timeout
# Solution: Ensure app listens on 0.0.0.0:$PORT
CMD ["streamlit", "run", "app.py", "--server.address=0.0.0.0", "--server.port=$PORT"]
```

### **Error: "Operation not permitted"**
```bash
# Cause: chmod restrictions
# Solution: Use pre-built commands or system permissions
RUN chmod +x script.sh  # Do this before USER directive
```

### **Error: "Environment variable not found"**
```bash
# Cause: Missing Railway environment variables
# Solution: Check Railway dashboard Variables tab
# Ensure values are complete (not truncated)
```

### **Error: "Port already in use"**
```bash
# Cause: Hardcoded port conflicts
# Solution: Use Railway's dynamic PORT
port = int(os.getenv('PORT', 8000))
```

---

## 🎯 SPECIFIC FIXES FOR TENDER SCRAPER

### **1. Supabase Connection:**
```python
# Fixed in src/database/supabase_client.py
self.client = create_client(
    self.url, 
    self.key,
    options={
        "auto_refresh_token": True,
        "persist_session": False  # Railway-friendly
    }
)
```

### **2. Environment Loading:**
```python
# Fixed in all modules
try:
    load_dotenv('tender.env')  # Local development
except:
    pass  # Railway uses system environment
```

### **3. Streamlit Configuration:**
```python
# Fixed in Dockerfile.railway
CMD ["streamlit", "run", "src/gui/streamlit_app.py", 
     "--server.port=$PORT", 
     "--server.address=0.0.0.0", 
     "--server.headless=true"]
```

### **4. Docker Build:**
```dockerfile
# Fixed permissions and simplified
COPY . .
RUN chown -R scraper:scraper /app
USER scraper
# No chmod needed
```

---

## 🚨 CRITICAL RAILWAY VARIABLES

### **Environment Variables (Railway Dashboard):**
```bash
# MUST BE COMPLETE - NOT TRUNCATED
SUPABASE_URL=https://iiuvcxvwzyottissoxks.supabase.co
SUPABASE_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImlpdXZjeHZ3enlvdHRpc3NveGtzIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTA4NjE5NTksImV4cCI6MjA2NjQzNzk1OX0.-iPqLXnpm0O3gAVhqyAGY4bp0cx2qWxvKdlgcCv7avY
SAM_GOV_API_KEY=USrXxDb0vQSWFDByZnzLWaDXW2ENP0fA7vvc0oI2
TED_API_KEY=53d4e768c7f54a749c9f1fac197389c1
LOG_LEVEL=INFO
DEFAULT_LIMIT=100
MAX_RETRIES=3
```

### **Railway-Specific Variables:**
```bash
# Auto-provided by Railway
PORT=8000  # Or dynamic port
RAILWAY_ENVIRONMENT=production
RAILWAY_SERVICE_NAME=tender-scraper
RAILWAY_PUBLIC_DOMAIN=your-app.railway.app
```

---

## 📚 RAILWAY DOCUMENTATION REFERENSER

### **Essential Reading:**
1. **[Railway Foundations](https://docs.railway.com/guides/foundations)** - Core concepts
2. **[Docker on Railway](https://docs.railway.com/guides/dockerfiles)** - Docker best practices
3. **[Environment Variables](https://docs.railway.com/guides/variables)** - Variable management
4. **[Public Networking](https://docs.railway.com/guides/public-networking)** - Domain setup
5. **[Health Checks](https://docs.railway.com/guides/healthchecks)** - Service monitoring

### **Advanced Topics:**
- **[Build Configuration](https://docs.railway.com/guides/builds)** - Custom build settings
- **[Deployment Options](https://docs.railway.com/guides/deployments)** - Advanced deployment
- **[Logging](https://docs.railway.com/guides/logs)** - Log management
- **[CLI Usage](https://docs.railway.com/develop/cli)** - Local development

---

## 🎉 SUCCESS INDICATORS

### **Deployment Successful When:**
- ✅ **Build completes** without errors
- ✅ **Health check passes** (200 status)
- ✅ **Public URL accessible** 
- ✅ **Environment variables loaded**
- ✅ **Database connection works**
- ✅ **Logs show** "You can now view your Streamlit app"

### **Expected Railway Logs:**
```bash
🚂 Railway starting...
✅ SUPABASE_URL: https://iiuvcxvwzyottissoxks...
✅ SUPABASE_KEY: eyJhbGciOiJIUzI1NiIsInR5c...
✅ SupabaseClient import successful
✅ SupabaseClient initialized
✅ Connection test: True
🚀 Starting Streamlit...
You can now view your Streamlit app in your browser.
```

---

## 🔄 QUICK DEPLOYMENT WORKFLOW

### **1. Local Testing:**
```bash
# Test locally with environment
python3 debug_env.py
streamlit run src/gui/streamlit_app.py
```

### **2. Git Push:**
```bash
git add .
git commit -m "Fix Railway deployment issues"
git push origin main
```

### **3. Railway Auto-Deploy:**
- Check Railway dashboard for build progress
- Monitor logs for errors
- Verify health check passes
- Test public URL

### **4. Troubleshooting:**
```bash
# If deployment fails:
1. Check Railway build logs
2. Verify environment variables
3. Test health check endpoint
4. Review port binding
```

---

**🎯 S tem vodičem bo Railway deployment uspešen na prvi poskus!**

*Dokument posodobljen: 2025-07-07*
*Status: Production-ready Railway deployment guide*
*Avtor: Claude (Railway expert)*