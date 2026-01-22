# 🔄 NEW CREDIT SYSTEM - IMPLEMENTATION PLAN
**Date:** January 17, 2026  
**Status:** 📋 PLANNING - NOT YET IMPLEMENTED  
**Complexity:** HIGH (Major System Change)

---

## 🎯 SYSTEM OVERVIEW

### **Current System (OLD - To Be Replaced):**
- ❌ Everyone starts with 5 credits
- ❌ Credits decrease when revealing contacts
- ❌ Credits reset 5 months from first use

### **New System (REQUIRED):**
- ✅ Everyone starts with **0 credits**
- ✅ Earn **1 credit per blood request** created
- ✅ Maximum **5 credits** in 5 months
- ✅ Credits **spent** to reveal donor contacts
- ✅ **Time-based credit availability**
- ✅ **Service hours** for contact reveals

---

## 📋 COMPLETE REQUIREMENTS

### **1. Credit Earning Rules**

#### **A. Basic Rules:**
- Start with: **0 credits**
- Earn: **1 credit per blood request** created
- Maximum: **5 credits** in 5 months
- After 5 credits: Can still create requests, but won't earn more credits

#### **B. Time-Based Availability (IST):**

**Request Created BEFORE 4:00 PM:**
- Credit is **available immediately** (same day)
- Can be used to reveal contacts same day (if within service hours)

**Request Created AFTER 4:00 PM:**
- Credit is **pending**
- Becomes available **next day at 8:00 AM**
- Cannot be used until then

**Example:**
```
3:00 PM: Create request → 1 credit available NOW
5:00 PM: Create request → 1 credit pending (available tomorrow 8 AM)
```

---

### **2. Credit Spending Rules**

#### **A. Usage:**
- 1 credit = Reveal 1 donor contact
- Credits are consumed when contact is revealed
- Cannot reveal if 0 credits available

#### **B. Service Hours (IST):**
- **Allowed:** 8:00 AM - 4:00 PM (8 hours window)
- **Blocked:** 4:00 PM - 8:00 AM (16 hours)

**Outside service hours:**
- "Reveal Contact" button is **disabled**
- Message: "Contact reveals available 8 AM - 4 PM IST"
- User can see donors but cannot reveal contacts

---

### **3. Credit Reset Rules**

#### **A. 5-Month Cycle:**
- Timer starts: When user earns **5th credit**
- Timer duration: **5 months** from 5th credit date
- After 5 months: **All credits reset to 0**
- New cycle: Can earn 5 fresh credits again

#### **B. Example Timeline:**
```
Jan 1:  Request #1 → 1 credit
Jan 5:  Request #2 → 2 credits
Jan 10: Request #3 → 3 credits
Jan 15: Request #4 → 4 credits
Jan 20: Request #5 → 5 credits ✅ 5-MONTH TIMER STARTS
Jan 25: Request #6 → Still 5 credits (no new credit)
Feb 1:  Reveal contact → 4 credits left
Feb 5:  Request #7 → Still 4 credits (limit reached)
June 20: (5 months later) → RESET to 0 credits
June 21: Request #8 → 1 credit (new cycle)
```

---

### **4. Request Creation Rules**

#### **A. Always Allowed:**
- Users can **always create blood requests**
- No limit on number of requests
- Requests are never blocked

#### **B. Credit Award Logic:**
```javascript
if (user has < 5 credits in last 5 months) {
    Award 1 credit
    if (time < 4 PM) {
        Credit available immediately
    } else {
        Credit available tomorrow 8 AM
    }
} else {
    Don't award credit
    Show message: "Credit limit reached (5/5)"
}
```

---

## 🗄️ DATABASE CHANGES REQUIRED

### **New Table: `credit_transactions`**

```sql
CREATE TABLE credit_transactions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES auth.users(id) NOT NULL,
    request_id UUID REFERENCES requests(id) NOT NULL,
    credit_earned_at TIMESTAMP WITH TIME ZONE NOT NULL,
    credit_available_at TIMESTAMP WITH TIME ZONE NOT NULL,
    credit_used_at TIMESTAMP WITH TIME ZONE,
    donor_id UUID REFERENCES profiles(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Indexes
CREATE INDEX idx_credit_user ON credit_transactions(user_id);
CREATE INDEX idx_credit_available ON credit_transactions(credit_available_at);
CREATE INDEX idx_credit_used ON credit_transactions(credit_used_at);
```

### **Fields Explained:**
- `user_id`: Who earned the credit
- `request_id`: Which request earned the credit
- `credit_earned_at`: When request was created
- `credit_available_at`: When credit becomes usable (based on 4 PM rule)
- `credit_used_at`: When credit was spent (NULL if unused)
- `donor_id`: Which donor contact was revealed (NULL if unused)

---

## 💻 CODE CHANGES REQUIRED

### **1. BloodContext.jsx - Major Rewrite**

#### **Current Logic to Remove:**
```javascript
// OLD - Remove this
const recentReveals = useMemo(() => {
    const fiveMonthsAgo = new Date();
    fiveMonthsAgo.setMonth(fiveMonthsAgo.getMonth() - 5);
    return accessLogs.filter(log => new Date(log.created_at) > fiveMonthsAgo);
}, [accessLogs, user]);

const creditsRemaining = useMemo(() => 
    Math.max(0, MAX_CREDITS - recentReveals.length), 
    [recentReveals]
);
```

#### **New Logic to Add:**
```javascript
// NEW - Add this
const [creditTransactions, setCreditTransactions] = useState([]);

// Fetch credit transactions
const fetchCreditTransactions = async () => {
    if (!user) return;
    const { data } = await supabase
        .from('credit_transactions')
        .select('*')
        .eq('user_id', user.id);
    setCreditTransactions(data || []);
};

// Calculate available credits
const availableCredits = useMemo(() => {
    const now = new Date();
    const fiveMonthsAgo = new Date();
    fiveMonthsAgo.setMonth(fiveMonthsAgo.getMonth() - 5);
    
    return creditTransactions.filter(tx => 
        new Date(tx.credit_earned_at) > fiveMonthsAgo &&
        new Date(tx.credit_available_at) <= now &&
        !tx.credit_used_at
    ).length;
}, [creditTransactions]);

// Calculate pending credits
const pendingCredits = useMemo(() => {
    const now = new Date();
    const fiveMonthsAgo = new Date();
    fiveMonthsAgo.setMonth(fiveMonthsAgo.getMonth() - 5);
    
    return creditTransactions.filter(tx => 
        new Date(tx.credit_earned_at) > fiveMonthsAgo &&
        new Date(tx.credit_available_at) > now &&
        !tx.credit_used_at
    ).length;
}, [creditTransactions]);

// Calculate total credits (available + pending)
const totalCredits = availableCredits + pendingCredits;

// Check if service is open (8 AM - 4 PM IST)
const isServiceOpen = useMemo(() => {
    const now = new Date();
    const istTime = new Date(now.toLocaleString('en-US', { timeZone: 'Asia/Kolkata' }));
    const hour = istTime.getHours();
    return hour >= 8 && hour < 16; // 8 AM to 4 PM
}, []);

// Calculate next reset date
const nextResetDate = useMemo(() => {
    const fiveMonthsAgo = new Date();
    fiveMonthsAgo.setMonth(fiveMonthsAgo.getMonth() - 5);
    
    const recentCredits = creditTransactions
        .filter(tx => new Date(tx.credit_earned_at) > fiveMonthsAgo)
        .sort((a, b) => new Date(a.credit_earned_at) - new Date(b.credit_earned_at));
    
    if (recentCredits.length >= 5) {
        const fifthCredit = recentCredits[4];
        const resetDate = new Date(fifthCredit.credit_earned_at);
        resetDate.setMonth(resetDate.getMonth() + 5);
        return resetDate;
    }
    return null;
}, [creditTransactions]);
```

---

### **2. Request Creation - Award Credits**

#### **In RequestBlood.jsx (or wherever requests are created):**

```javascript
const createRequest = async (requestData) => {
    // 1. Create the request
    const { data: newRequest, error } = await supabase
        .from('requests')
        .insert(requestData)
        .select()
        .single();
    
    if (error) throw error;
    
    // 2. Check if user should get a credit
    const fiveMonthsAgo = new Date();
    fiveMonthsAgo.setMonth(fiveMonthsAgo.getMonth() - 5);
    
    const { data: recentCredits } = await supabase
        .from('credit_transactions')
        .select('*')
        .eq('user_id', user.id)
        .gte('credit_earned_at', fiveMonthsAgo.toISOString());
    
    const totalCredits = recentCredits?.length || 0;
    
    if (totalCredits < 5) {
        // Award credit
        const now = new Date();
        const istTime = new Date(now.toLocaleString('en-US', { timeZone: 'Asia/Kolkata' }));
        const hour = istTime.getHours();
        
        let creditAvailableAt;
        if (hour < 16) { // Before 4 PM
            creditAvailableAt = now;
        } else { // After 4 PM
            const tomorrow = new Date(istTime);
            tomorrow.setDate(tomorrow.getDate() + 1);
            tomorrow.setHours(8, 0, 0, 0);
            creditAvailableAt = tomorrow;
        }
        
        await supabase
            .from('credit_transactions')
            .insert({
                user_id: user.id,
                request_id: newRequest.id,
                credit_earned_at: now,
                credit_available_at: creditAvailableAt
            });
        
        alert('✅ Request created! 1 credit earned.');
    } else {
        alert('✅ Request created! (Credit limit reached: 5/5)');
    }
};
```

---

### **3. Contact Reveal - Spend Credits**

#### **In FindDonors.jsx:**

```javascript
const revealContact = async (donorId) => {
    // 1. Check service hours
    const now = new Date();
    const istTime = new Date(now.toLocaleString('en-US', { timeZone: 'Asia/Kolkata' }));
    const hour = istTime.getHours();
    
    if (hour < 8 || hour >= 16) {
        alert('❌ Contact reveals are only available 8 AM - 4 PM IST');
        return;
    }
    
    // 2. Check available credits
    if (availableCredits <= 0) {
        alert('❌ No credits available. Create a blood request to earn credits.');
        return;
    }
    
    // 3. Find an unused, available credit
    const fiveMonthsAgo = new Date();
    fiveMonthsAgo.setMonth(fiveMonthsAgo.getMonth() - 5);
    
    const { data: unusedCredit } = await supabase
        .from('credit_transactions')
        .select('*')
        .eq('user_id', user.id)
        .gte('credit_earned_at', fiveMonthsAgo.toISOString())
        .lte('credit_available_at', now.toISOString())
        .is('credit_used_at', null)
        .order('credit_available_at', { ascending: true })
        .limit(1)
        .single();
    
    if (!unusedCredit) {
        alert('❌ No available credits');
        return;
    }
    
    // 4. Mark credit as used
    await supabase
        .from('credit_transactions')
        .update({
            credit_used_at: now,
            donor_id: donorId
        })
        .eq('id', unusedCredit.id);
    
    // 5. Log the access (existing table)
    await supabase
        .from('donor_access_logs')
        .insert({
            user_id: user.id,
            donor_id: donorId
        });
    
    // 6. Reveal contact
    // ... existing reveal logic
};
```

---

### **4. UI Updates**

#### **A. Layout.jsx - Credit Display:**

```jsx
<div className="bg-red-600 text-white py-2 px-4">
    <div className="flex items-center justify-center gap-4 text-sm">
        <ShieldCheck className="w-4 h-4" />
        <span>CREDITS:</span>
        <span className="font-bold">
            {availableCredits} available
            {pendingCredits > 0 && ` / ${pendingCredits} pending`}
            {' / 5 max'}
        </span>
        {!isServiceOpen && (
            <span className="text-red-200 text-xs">
                (Reveals: 8 AM - 4 PM)
            </span>
        )}
        {nextResetDate && totalCredits >= 5 && (
            <span className="text-xs">
                Resets: {nextResetDate.toLocaleDateString()}
            </span>
        )}
    </div>
</div>
```

#### **B. FindDonors.jsx - Reveal Button:**

```jsx
<button
    onClick={() => revealContact(donor.id)}
    disabled={!isServiceOpen || availableCredits <= 0}
    className={`px-4 py-2 rounded-lg ${
        !isServiceOpen || availableCredits <= 0
            ? 'bg-gray-300 cursor-not-allowed'
            : 'bg-red-600 hover:bg-red-700'
    }`}
>
    {!isServiceOpen ? (
        <>🔒 Service Closed (8 AM - 4 PM)</>
    ) : availableCredits <= 0 ? (
        <>🔒 No Credits (Create Request)</>
    ) : (
        <>🔓 Reveal Contact ({availableCredits} left)</>
    )}
</button>
```

#### **C. Request Success Message:**

```jsx
{requestCreated && (
    <div className="bg-green-50 border border-green-200 rounded-lg p-4">
        <p className="text-green-900 font-bold">✅ Request Created Successfully!</p>
        {creditAwarded ? (
            <p className="text-sm text-green-700">
                🎉 1 credit earned! 
                {creditAvailableNow ? 
                    ' Available now.' : 
                    ' Available tomorrow at 8 AM.'
                }
            </p>
        ) : (
            <p className="text-sm text-orange-700">
                ℹ️ Credit limit reached (5/5). No additional credit earned.
            </p>
        )}
    </div>
)}
```

---

## 📊 MIGRATION PLAN

### **For Existing Users:**

**Option 1: Reset Everyone to 0**
- All users start fresh with 0 credits
- Fair but might frustrate existing users

**Option 2: Grandfather Existing Credits**
- Convert existing contact reveals to credit transactions
- Preserve current credit balance
- More complex but user-friendly

**Recommended:** Option 1 (Reset to 0) with announcement

---

## 🧪 TESTING CHECKLIST

### **Credit Earning:**
- [ ] New user has 0 credits
- [ ] Creating request before 4 PM → Credit available immediately
- [ ] Creating request after 4 PM → Credit pending until 8 AM next day
- [ ] After 5 credits → Can still create requests but no new credits
- [ ] Credits count correctly (available + pending)

### **Credit Spending:**
- [ ] Can reveal contact during service hours (8 AM - 4 PM)
- [ ] Cannot reveal outside service hours
- [ ] Credit is consumed after reveal
- [ ] Available credits decrease correctly

### **Reset Logic:**
- [ ] 5-month timer starts from 5th credit
- [ ] After 5 months, credits reset to 0
- [ ] Can earn fresh 5 credits after reset

### **UI Display:**
- [ ] Shows available/pending credits correctly
- [ ] Shows service hours message
- [ ] Shows reset date when at 5 credits
- [ ] Buttons disabled appropriately

---

## ⚠️ RISKS & CONSIDERATIONS

### **High Complexity:**
- This is a **major system change**
- Affects multiple components
- Requires database migration
- Needs extensive testing

### **User Impact:**
- Existing users will lose current credits
- Need clear communication/announcement
- May cause confusion initially

### **Development Time:**
- Estimated: **6-8 hours** of development
- Testing: **2-3 hours**
- Total: **1-2 days** of work

---

## 🚀 IMPLEMENTATION STEPS

### **Phase 1: Database (1 hour)**
1. Create `credit_transactions` table
2. Add indexes
3. Set up RLS policies

### **Phase 2: Backend Logic (3 hours)**
4. Update BloodContext.jsx
5. Add credit earning logic to request creation
6. Add credit spending logic to contact reveal
7. Add service hours check

### **Phase 3: UI Updates (2 hours)**
8. Update Layout.jsx credit display
9. Update FindDonors.jsx reveal button
10. Update request creation success messages
11. Add pending credits display

### **Phase 4: Testing (2 hours)**
12. Test credit earning (before/after 4 PM)
13. Test credit spending (service hours)
14. Test reset logic
15. Test edge cases

### **Phase 5: Deployment (1 hour)**
16. Migrate database
17. Deploy code
18. Announce changes to users
19. Monitor for issues

---

## 📝 RECOMMENDATION

**Given the complexity and time required, I recommend:**

1. **Create this implementation plan** ✅ (Done)
2. **Review and approve** the plan
3. **Schedule dedicated time** (1-2 days)
4. **Implement in phases** with testing
5. **Deploy with user announcement**

**This is NOT a quick fix - it's a complete system redesign.**

---

## ❓ QUESTIONS TO ANSWER BEFORE IMPLEMENTATION

1. **Migration:** Reset all users to 0 credits, or preserve existing?
2. **Announcement:** How to communicate this change to users?
3. **Timeline:** When should this be implemented?
4. **Testing:** Test on staging first, or directly on production?
5. **Rollback:** What if something goes wrong?

---

**Status:** 📋 PLAN COMPLETE - AWAITING APPROVAL  
**Next Step:** Review this plan and decide on implementation timeline

---

**This is a significant change. Please review carefully before proceeding!** ⚠️
