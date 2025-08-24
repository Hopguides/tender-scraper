-- Quick schema check for tenders table
SELECT column_name, data_type 
FROM information_schema.columns 
WHERE table_name = 'tenders' 
ORDER BY ordinal_position;

-- Alternative check
\d tenders;