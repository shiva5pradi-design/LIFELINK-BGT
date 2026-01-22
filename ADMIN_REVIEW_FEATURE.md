# Admin Review Dashboard - Implementation Summary

## Overview
Created an Admin Review Dashboard that allows administrators to approve or reject blood requests before they become visible to donors.

---

## Database Changes

### New Columns Added to `requests` Table:
- `approval_status` (TEXT): 'pending', 'approved', or 'rejected'
- `reviewed_by` (UUID): Reference to admin who reviewed
- `reviewed_at` (TIMESTAMP): When the review happened
- `rejection_reason` (TEXT): Optional reason for rejection

### Row Level Security (RLS) Updates:
- **Approved requests only** are visible to donors
- Users can always see their own requests (regardless of status)
- Admins can see all requests
- Admins can update approval status

### SQL File:
`admin_approval_schema.sql` - Run this in Supabase SQL Editor

---

## New Component

### `AdminReviewDashboard.jsx`
**Route**: `/admin-review`

**Features**:
- ✅ Table layout showing pending requests
- ✅ Real-time updates via Supabase subscriptions
- ✅ Approve button (one-click approval)
- ✅ Reject button (requires reason)
- ✅ Clear status indicators
- ✅ Admin-only access control

**UI Elements**:
- Pending count badge
- Patient information
- Blood group & units
- Location details
- Contact information
- Required by date
- Submission date
- Action buttons

---

## Updated Components

### 1. **App.jsx**
- Added route for `/admin-review`
- Imported `AdminReviewDashboard` component

### 2. **Layout.jsx**
- Added "Review Requests" link in admin dropdown menu (desktop)
- Added "Review Requests" link in mobile menu
- Uses ShieldCheck icon

### 3. **RecipientRequest.jsx**
- New requests now set `approval_status: 'pending'`
- Updated success message to inform users about admin approval
- "My Requests" section now shows approval status badges:
  - 🟡 **Pending Review** (yellow)
  - 🔴 **Rejected** (red)
  - 🟢 **Approved** (green)
- Request status (Active/Fulfilled) only shown for approved requests

---

## Workflow

### User Submits Request:
1. User fills out blood request form
2. Request is created with `approval_status = 'pending'`
3. User sees "Pending Review" badge in their requests
4. Request is **NOT visible** to donors

### Admin Reviews Request:
1. Admin navigates to `/admin-review`
2. Sees all pending requests in table format
3. Options:
   - **Approve**: Request becomes visible to donors immediately
   - **Reject**: Request is blocked, reason is logged

### After Approval:
1. Request status changes to `approved`
2. Request becomes visible in "Find Requests" page
3. Donors can see and contact the requester
4. User sees "✓ Approved" badge

### After Rejection:
1. Request status changes to `rejected`
2. Request remains hidden from donors
3. Rejection reason is stored
4. User sees "❌ Rejected" badge

---

## Access Control

### Admin Access:
- Only users with email `shiva5pradi@gmail.com` can access
- Admin sees "Review Requests" in account dropdown
- Admin can view all requests regardless of status

### Regular Users:
- Cannot access `/admin-review` (shows "Access Denied")
- Can only see their own requests
- Cannot see other users' pending/rejected requests

---

## Status Flow

```
User Submits Request
        ↓
   [PENDING] ← Not visible to donors
        ↓
   Admin Reviews
        ↓
    ┌───────┐
    ↓       ↓
[APPROVED] [REJECTED]
    ↓       ↓
Visible   Hidden
to donors forever
```

---

## Testing Checklist

- [ ] Run `admin_approval_schema.sql` in Supabase
- [ ] Submit a new blood request as regular user
- [ ] Verify request shows "Pending Review"
- [ ] Verify request is NOT visible in "Find Requests"
- [ ] Login as admin
- [ ] Navigate to "Review Requests"
- [ ] Approve a request
- [ ] Verify request appears in "Find Requests"
- [ ] Reject a request with reason
- [ ] Verify rejected request stays hidden
- [ ] Check rejection reason is logged

---

## Files Created/Modified

### Created:
1. `src/pages/AdminReviewDashboard.jsx` - Main review dashboard
2. `admin_approval_schema.sql` - Database schema updates

### Modified:
1. `src/App.jsx` - Added route
2. `src/components/Layout.jsx` - Added menu links
3. `src/pages/RecipientRequest.jsx` - Updated to use pending status

---

## Next Steps

1. **Run the SQL migration** in Supabase SQL Editor
2. **Test the workflow** end-to-end
3. **Optional enhancements**:
   - Email notifications to users on approval/rejection
   - Bulk approval feature
   - Filter/search in review dashboard
   - Audit log of all reviews
   - Rejection reason visible to users

---

## Important Notes

⚠️ **Existing requests**: The migration script automatically approves all existing requests to maintain backward compatibility.

⚠️ **RLS Policies**: Make sure to run the SQL script to update Row Level Security policies, otherwise the visibility logic won't work correctly.

✅ **Real-time**: The dashboard uses Supabase real-time subscriptions, so it updates automatically when new requests come in.
