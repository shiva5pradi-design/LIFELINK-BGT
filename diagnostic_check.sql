-- Quick diagnostic query to check if data exists
-- Run this in Supabase SQL Editor

-- 1. Check submissions
SELECT 
    id,
    donor_id,
    donation_date,
    status,
    blood_bank_name
FROM donation_submissions
ORDER BY created_at DESC
LIMIT 5;

-- 2. Check profiles
SELECT 
    id,
    name,
    blood_group,
    district
FROM profiles
WHERE is_donor = true
LIMIT 5;

-- 3. Check if donor_ids in submissions match profile ids
SELECT 
    ds.id as submission_id,
    ds.donor_id,
    p.name as donor_name,
    p.blood_group
FROM donation_submissions ds
LEFT JOIN profiles p ON ds.donor_id = p.id
WHERE ds.status = 'pending'
LIMIT 5;
