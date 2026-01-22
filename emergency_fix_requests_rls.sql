-- ==========================================
-- EMERGENCY FIX: RESTORE REQUESTS TABLE RLS
-- ==========================================
-- This script ensures the 'requests' table exists and has the correct RLS policies.
-- Lack of these policies causes the "Posting..." hang in Production.

-- 1. Ensure Table Exists (Safety Check)
CREATE TABLE IF NOT EXISTS public.requests (
    id uuid DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id uuid REFERENCES auth.users NOT NULL,
    patient_name text NOT NULL,
    blood_group text NOT NULL,
    hospital text NOT NULL,
    mrid text,
    units integer DEFAULT 1,
    contact_number text NOT NULL,
    date_required date NOT NULL,
    state text,
    district text,
    status text DEFAULT 'active',
    approval_status text DEFAULT 'pending', -- pending, approved, rejected
    is_deleted boolean DEFAULT false,
    rejection_reason text,
    created_at timestamptz DEFAULT now(),
    updated_at timestamptz DEFAULT now()
);

-- 2. Update status columns if they don't exist (Migration safety)
DO $$
BEGIN
    ALTER TABLE public.requests ADD COLUMN IF NOT EXISTS approval_status text DEFAULT 'pending';
    ALTER TABLE public.requests ADD COLUMN IF NOT EXISTS rejection_reason text;
EXCEPTION
    WHEN duplicate_column THEN RAISE NOTICE 'Columns already exist';
END $$;

-- 3. Enable RLS
ALTER TABLE public.requests ENABLE ROW LEVEL SECURITY;

-- 4. Re-apply Policies (Drop first to avoid conflicts)
DROP POLICY IF EXISTS "Users can view all approved requests" ON public.requests;
DROP POLICY IF EXISTS "Users can view own requests" ON public.requests;
DROP POLICY IF EXISTS "Users can insert own requests" ON public.requests;
DROP POLICY IF EXISTS "Users can update own requests" ON public.requests;
DROP POLICY IF EXISTS "Admins can view all requests" ON public.requests;
DROP POLICY IF EXISTS "Admins can update all requests" ON public.requests;

-- Policy A: Public/Users can see Approved Requests (for finding donors)
CREATE POLICY "Users can view all approved requests" 
ON public.requests FOR SELECT 
USING (approval_status = 'approved' AND is_deleted = false);

-- Policy B: Users can see their own requests (even pending/rejected)
CREATE POLICY "Users can view own requests" 
ON public.requests FOR SELECT 
USING (auth.uid() = user_id);

-- Policy C: Users can create requests (CRITICAL FOR "POSTING...")
CREATE POLICY "Users can insert own requests" 
ON public.requests FOR INSERT 
WITH CHECK (auth.uid() = user_id);

-- Policy D: Users can update own requests (e.g. mark fulfilled)
CREATE POLICY "Users can update own requests" 
ON public.requests FOR UPDATE 
USING (auth.uid() = user_id);

-- Policy E: Admins can see EVERYTHING
-- (Replace email with your specific admin email if needed, or use domain check)
CREATE POLICY "Admins can view all requests" 
ON public.requests FOR SELECT 
TO authenticated 
USING (auth.jwt() ->> 'email' = 'shiva5pradi@gmail.com');

-- Policy F: Admins can update EVERYTHING (Approve/Reject)
CREATE POLICY "Admins can update all requests" 
ON public.requests FOR UPDATE 
TO authenticated 
USING (auth.jwt() ->> 'email' = 'shiva5pradi@gmail.com');

-- Done
DO $$
BEGIN
    RAISE NOTICE 'Requests table RLS restored successfully.';
END $$;
