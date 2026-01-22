-- ==========================================
-- LifeLink Production Setup Script
-- ==========================================

-- 1. Update Profiles Table
-- Adds tracking for stats and availability logic
ALTER TABLE profiles 
ADD COLUMN IF NOT EXISTS verified_donations_count INTEGER DEFAULT 0,
ADD COLUMN IF NOT EXISTS last_verified_donation_date TIMESTAMPTZ,
ADD COLUMN IF NOT EXISTS last_donated_date TIMESTAMPTZ,
ADD COLUMN IF NOT EXISTS is_verified_donor BOOLEAN DEFAULT FALSE;

-- 2. Create Donation Submissions Table
-- Stores requests, proofs, and approval status
CREATE TABLE IF NOT EXISTS donation_submissions (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  donor_id UUID REFERENCES profiles(id) ON DELETE CASCADE NOT NULL,
  
  -- Details
  blood_bank_name TEXT NOT NULL,
  blood_bank_location TEXT NOT NULL,
  donation_date DATE NOT NULL,
  donation_type TEXT NOT NULL,
  units_donated INTEGER DEFAULT 1,
  additional_notes TEXT,
  
  -- Proofs
  certificate_image_path TEXT,
  donation_photo_path TEXT,
  
  -- Status
  status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected')),
  admin_notes TEXT,
  reviewed_at TIMESTAMPTZ,
  
  -- Certificate
  certificate_number TEXT,
  certificate_generated_at TIMESTAMPTZ,
  
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 3. Enable Security (RLS)
ALTER TABLE donation_submissions ENABLE ROW LEVEL SECURITY;

-- Clean up existing policies if any to avoid errors
DROP POLICY IF EXISTS "Users can view own submissions" ON donation_submissions;
DROP POLICY IF EXISTS "Users can create submissions" ON donation_submissions;
DROP POLICY IF EXISTS "Admins can view all" ON donation_submissions;
DROP POLICY IF EXISTS "Admins can update all" ON donation_submissions;

-- Create Policies
CREATE POLICY "Users can view own submissions" ON donation_submissions
FOR SELECT TO authenticated USING (auth.uid() = donor_id);

CREATE POLICY "Users can create submissions" ON donation_submissions
FOR INSERT TO authenticated WITH CHECK (auth.uid() = donor_id);

-- IMPORTANT: Replace 'lifelinkbgt@gmail.com' with your actual admin email(s)
CREATE POLICY "Admins can view all" ON donation_submissions
FOR SELECT TO authenticated USING (auth.jwt() ->> 'email' IN ('lifelinkbgt@gmail.com'));

CREATE POLICY "Admins can update all" ON donation_submissions
FOR UPDATE TO authenticated USING (auth.jwt() ->> 'email' IN ('lifelinkbgt@gmail.com'));

-- 4. Setup Storage Bucket
INSERT INTO storage.buckets (id, name, public) 
VALUES ('donation-proofs', 'donation-proofs', true)
ON CONFLICT (id) DO NOTHING;

-- 5. Storage Policies
DROP POLICY IF EXISTS "Authenticated users can upload proofs" ON storage.objects;
DROP POLICY IF EXISTS "Public can view proofs" ON storage.objects;
DROP POLICY IF EXISTS "Enable delete for users" ON storage.objects;

CREATE POLICY "Authenticated users can upload proofs" ON storage.objects
FOR INSERT TO authenticated
WITH CHECK (bucket_id = 'donation-proofs');

CREATE POLICY "Public can view proofs" ON storage.objects
FOR SELECT TO public
USING (bucket_id = 'donation-proofs');

CREATE POLICY "Enable delete for users" ON storage.objects
FOR DELETE TO authenticated
USING (bucket_id = 'donation-proofs');
