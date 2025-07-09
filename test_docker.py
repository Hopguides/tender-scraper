#!/usr/bin/env python3
"""
Docker local test - simulate Railway Docker environment
"""

import os
import sys
import subprocess
import time
from dotenv import load_dotenv

def test_docker_build():
    print("🐳 DOCKER BUILD TEST")
    print("=" * 30)
    
    try:
        # Build the Railway Docker image
        build_cmd = [
            'docker', 'build', 
            '-f', 'Dockerfile.railway',
            '-t', 'tender-scraper-railway',
            '.'
        ]
        
        print(f"Building: {' '.join(build_cmd)}")
        
        result = subprocess.run(build_cmd, capture_output=True, text=True, timeout=300)
        
        if result.returncode == 0:
            print("✅ Docker build successful")
            return True
        else:
            print("❌ Docker build failed:")
            print(result.stderr)
            return False
            
    except Exception as e:
        print(f"❌ Docker build error: {e}")
        return False

def test_docker_run():
    print("\n🏃 DOCKER RUN TEST")
    print("=" * 30)
    
    # Load local environment for Docker
    load_dotenv('tender.env')
    
    # Get environment variables
    env_vars = [
        'SUPABASE_URL',
        'SUPABASE_KEY', 
        'SAM_GOV_API_KEY',
        'TED_API_KEY'
    ]
    
    # Build docker run command with environment variables
    run_cmd = [
        'docker', 'run',
        '-p', '8501:8501',
        '-e', 'PORT=8501'
    ]
    
    # Add environment variables
    for var in env_vars:
        value = os.getenv(var)
        if value:
            run_cmd.extend(['-e', f'{var}={value}'])
    
    # Add image name
    run_cmd.append('tender-scraper-railway')
    
    print(f"Running: docker run -p 8501:8501 -e PORT=8501 [env vars] tender-scraper-railway")
    
    try:
        # Start Docker container
        process = subprocess.Popen(run_cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        
        # Wait for startup
        print("⏳ Waiting for container startup...")
        time.sleep(10)
        
        # Check if container is running
        if process.poll() is None:
            print("✅ Docker container started successfully")
            print("🌐 Test URL: http://localhost:8501")
            
            # Test HTTP request
            try:
                import requests
                response = requests.get('http://localhost:8501', timeout=5)
                if response.status_code == 200:
                    print("✅ HTTP response successful")
                    success = True
                else:
                    print(f"❌ HTTP response failed: {response.status_code}")
                    success = False
            except Exception as e:
                print(f"❌ HTTP test failed: {e}")
                success = False
            
            # Stop container
            process.terminate()
            process.wait()
            
            return success
        else:
            print("❌ Docker container failed to start")
            stdout, stderr = process.communicate()
            print(f"STDOUT: {stdout}")
            print(f"STDERR: {stderr}")
            return False
            
    except Exception as e:
        print(f"❌ Docker run error: {e}")
        return False

def main():
    print("🧪 DOCKER LOCAL TEST")
    print("=" * 50)
    
    # Test Docker build
    build_ok = test_docker_build()
    
    if not build_ok:
        print("\n❌ Docker build failed - cannot proceed with run test")
        return False
    
    # Test Docker run
    run_ok = test_docker_run()
    
    print("\n📊 DOCKER TEST SUMMARY")
    print("=" * 25)
    print(f"Build: {'✅ PASS' if build_ok else '❌ FAIL'}")
    print(f"Run: {'✅ PASS' if run_ok else '❌ FAIL'}")
    
    if build_ok and run_ok:
        print("\n🎉 DOCKER TESTS PASSED - Railway deployment should work!")
        return True
    else:
        print("\n❌ DOCKER TESTS FAILED - Fix issues before Railway deployment")
        return False

if __name__ == "__main__":
    success = main()
    sys.exit(0 if success else 1)