#!/bin/bash

# Export Supabase Database Schema
# Note: You'll need the database password

echo "🗄️  Exporting Supabase database schema..."
echo ""
echo "Database connection details:"
echo "- Host: db.iiuvcxvwzyottissoxks.supabase.co"
echo "- Database: postgres"
echo "- Username: postgres"
echo "- Port: 5432"
echo ""
echo "⚠️  You'll need to enter the database password when prompted."
echo ""

# Create backups directory
mkdir -p backups

# Export schema
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
OUTPUT_FILE="backups/schema_${TIMESTAMP}.sql"

pg_dump -h db.iiuvcxvwzyottissoxks.supabase.co \
        -U postgres \
        -d postgres \
        -p 5432 \
        --schema-only \
        --no-owner \
        --no-privileges \
        > "$OUTPUT_FILE"

if [ $? -eq 0 ]; then
    echo "✅ Schema exported successfully to: $OUTPUT_FILE"
    echo ""
    echo "📊 File info:"
    ls -lh "$OUTPUT_FILE"
    echo ""
    echo "🔍 Preview (first 20 lines):"
    head -20 "$OUTPUT_FILE"
else
    echo "❌ Export failed. Please check your password and connection."
    rm -f "$OUTPUT_FILE"
fi