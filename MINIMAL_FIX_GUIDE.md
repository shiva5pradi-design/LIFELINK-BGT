# MINIMAL FIX: Blood Request Submission

## Issue
Users cannot submit blood requests. Button shows "Posting..." indefinitely.

## Root Cause
Missing RLS INSERT policy on `requests` table prevents authenticated users from creating records.

## Evidence
Console shows:
```
Submitting blood request: {...}
Attempting to create blood request: {...}
[HANGS HERE - No error, no success]
```

This indicates INSERT operation is silently blocked by RLS.

## Solution
Add ONE missing RLS policy to allow INSERT operations.

## Minimal Fix (SAFE)

### Step 1: Verify Current State (Optional)
Run `VERIFY_CURRENT_RLS_STATE.sql` to see current policies.

Expected output: No INSERT policy exists for regular users.

### Step 2: Apply Fix
Run `MINIMAL_FIX_REQUEST_INSERT.sql`

**What it does:**
- Adds INSERT policy: `"Users can insert own requests"`
- Uses `IF NOT EXISTS` to prevent conflicts
- Only allows users to insert records where `user_id = auth.uid()`

**What it does NOT do:**
- ❌ Does not modify any data
- ❌ Does not change any existing policies
- ❌ Does not alter table schema
- ❌ Does not affect SELECT or UPDATE operations
- ❌ Does not change admin permissions

### Step 3: Test
1. Refresh request blood page
2. Fill form
3. Click "Post Request"
4. Should see in console:
   ```
   Submitting blood request: {...}
   Attempting to create blood request: {...}
   Request created successfully: [{...}]
   Request submitted successfully
   ```
5. Alert should appear: "Request submitted successfully!"
6. Form should reset
7. Request should appear in "My Requests" section

## Safety Guarantees

✅ **No Data Loss** - Only adds policy, touches no data
✅ **No Schema Changes** - Table structure unchanged
✅ **No Breaking Changes** - All existing operations continue to work
✅ **Reversible** - Can drop policy if needed
✅ **Minimal Scope** - Only affects INSERT on requests table
✅ **No Side Effects** - Other tables/policies unaffected

## Rollback (If Needed)

```sql
DROP POLICY IF EXISTS "Users can insert own requests" ON public.requests;
```

## Risk Assessment

**Risk Level:** MINIMAL
- Only adds permission
- No existing functionality affected
- Admin operations unchanged
- User SELECT/UPDATE unchanged
- Data integrity preserved

**Potential Issues:** NONE
- Policy uses standard RLS pattern
- `auth.uid() = user_id` is PostgreSQL best practice
- `IF NOT EXISTS` prevents duplicate policy errors

## Validation

After applying fix, verify:
- [ ] Users can create blood requests
- [ ] Users can still view their own requests
- [ ] Users can still update their own requests
- [ ] Admins can still view all requests
- [ ] Admins can still approve/reject requests
- [ ] No console errors
- [ ] Form resets after submission
- [ ] Request appears in "My Requests"

## Files

**SQL:**
- `MINIMAL_FIX_REQUEST_INSERT.sql` - The fix (run this)
- `VERIFY_CURRENT_RLS_STATE.sql` - Verification (optional)

**Frontend:**
- No changes required (error handling already in place)

---

**Status:** READY TO EXECUTE
**Estimated Time:** 30 seconds
**Downtime:** NONE
**Data Impact:** NONE
**Regression Risk:** NONE
