
import { createClient } from '@supabase/supabase-js';

const supabaseUrl = 'https://dmpusfikggjxbtwwlgfw.supabase.co';
const supabaseKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImRtcHVzZmlrZ2dqeGJ0d3dsZ2Z3Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3Njc1MDkxMTQsImV4cCI6MjA4MzA4NTExNH0.u8MAuz9vXO3ac1gIWv8TteqoYdCOgsX2nzYTJwdQqHg';

const supabase = createClient(supabaseUrl, supabaseKey);

async function debug() {
    console.log("--- DEBUGGING DATA RELATIONSHIPS ---");

    // 1. Fetch Submissions with JOIN
    const { data: submissions, error } = await supabase
        .from('donation_submissions')
        .select(`
            id,
            donor_id,
            status,
            donor:donor_id (
                name,
                blood_group
            )
        `)
        .limit(5);

    if (error) {
        console.error("Query Error:", error);
    } else {
        console.log("Submissions Found:", submissions.length);
        submissions.forEach(sub => {
            console.log(`\nSubmission [${sub.id}]`);
            console.log(`  - Donor ID (FK): ${sub.donor_id}`);
            console.log(`  - Linked Donor Data:`, sub.donor);

            // If donor is null, let's verify if the profile actually exists
            if (!sub.donor) {
                checkProfile(sub.donor_id);
            }
        });
    }
}

async function checkProfile(id) {
    const { data, error } = await supabase
        .from('profiles')
        .select('*')
        .eq('id', id)
        .single();

    console.log(`  -> Direct Profile Fetch [${id}]:`, error ? `ERROR: ${error.message}` : (data ? "FOUND" : "NOT FOUND"));
    if (data) console.log("     Profile Data:", data);
}

debug();
