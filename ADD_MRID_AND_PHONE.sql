-- SUPPORT FOR MRID AND SEPARATE PHONE NUMBER
-- Run this in Production Supabase SQL Editor

-- 1. Create the new contact_number column
ALTER TABLE requests ADD COLUMN IF NOT EXISTS contact_number TEXT;

-- 2. Data Migration: Move existing phone numbers (incorrectly stored in 'mrid') to the new column
--    This ensures we don't lose contact info for existing requests.
UPDATE requests 
SET contact_number = mrid 
WHERE contact_number IS NULL AND mrid IS NOT NULL;

-- 3. Reset the 'mrid' column
--    Now that phone numbers are safe in 'contact_number', we clear 'mrid' 
--    so it can be used for the new Hospital Patient Record Number.
UPDATE requests 
SET mrid = NULL;

-- 4. Comment (Documentation)
COMMENT ON COLUMN requests.mrid IS 'Hospital Medical Record ID (Patient Record Number)';
COMMENT ON COLUMN requests.contact_number IS 'Contact Phone Number for the request';
