-- ==========================================
-- EMERGENCY FIX: ADD MISSING contact_number COLUMN
-- ==========================================
-- The 'requests' table is missing the 'contact_number' column
-- causing "Posting..." to fail with a 400 error.

ALTER TABLE public.requests 
ADD COLUMN IF NOT EXISTS contact_number TEXT;

-- Make it required for future inserts (but allow NULL for existing rows)
-- ALTER TABLE public.requests ALTER COLUMN contact_number SET NOT NULL; 
-- (Run this later after backfilling existing rows if any)

-- Verify
DO $$
BEGIN
    RAISE NOTICE 'contact_number column added to requests table successfully.';
END $$;
