-- Create the donors table
create table donors (
  id uuid default uuid_generate_v4() primary key,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null,
  name text not null,
  phone text unique not null,
  blood_group text not null,
  last_donated date
);

-- Create the requests table
create table requests (
  id uuid default uuid_generate_v4() primary key,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null,
  patient_name text not null,
  blood_group text not null,
  hospital text not null,
  mrid text,
  units integer default 1,
  date_required date not null
);

-- Set up Row Level Security (RLS) - Optional for now: ALLOW ALL
alter table donors enable row level security;
alter table requests enable row level security;

create policy "Public donors are viewable by everyone." on donors for select using (true);
create policy "Anyone can insert a donor." on donors for insert with check (true);
create policy "Public requests are viewable by everyone." on requests for select using (true);
create policy "Anyone can insert a request." on requests for insert with check (true);
