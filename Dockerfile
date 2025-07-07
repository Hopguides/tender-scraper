FROM python:3.11-slim

# Nastavi delovni direktorij
WORKDIR /app

# Kopiraj requirements in jih namesti
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Kopiraj aplikacijo
COPY . .

# Nastavi environment variables
ENV PYTHONPATH=/app
ENV PYTHONUNBUFFERED=1

# Ustvari non-root uporabnika
RUN useradd --create-home --shell /bin/bash scraper
RUN chown -R scraper:scraper /app
USER scraper

# Nastavi health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
  CMD python main.py test-connections || exit 1

# Nastavi default ukaz
CMD ["python", "main.py", "scrape-all"]