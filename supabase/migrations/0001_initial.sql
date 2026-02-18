CREATE TYPE client_status AS ENUM ('prospect', 'active', 'paused', 'churned');

CREATE TYPE project_status AS ENUM ('briefing', 'production', 'review', 'delivered', 'invoiced');

CREATE TYPE deliverable_type AS ENUM ('logo', 'website', 'copy', 'video', 'photo', 'social', 'other');

CREATE TYPE deliverable_status AS ENUM ('brief', 'in-progress', 'internal-review', 'client-review', 'approved', 'delivered');

CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

CREATE TABLE IF NOT EXISTS client (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  company_name TEXT NOT NULL,
  contact_person TEXT DEFAULT '',
  email TEXT DEFAULT '',
  phone TEXT DEFAULT '',
  country TEXT DEFAULT '',
  contract_value NUMERIC DEFAULT 0,
  status TEXT NOT NULL DEFAULT 'prospect'::client_status,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_client_user_id ON client (user_id);

CREATE TRIGGER trg_client_updated_at BEFORE UPDATE ON client FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TABLE IF NOT EXISTS project (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  client_id UUID NOT NULL REFERENCES client(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  project_manager_name TEXT DEFAULT '',
  start_date TIMESTAMPTZ DEFAULT null,
  deadline TIMESTAMPTZ DEFAULT null,
  budget NUMERIC DEFAULT 0,
  status TEXT NOT NULL DEFAULT 'briefing'::project_status,
  description TEXT DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_project_user_id ON project (user_id);

CREATE INDEX idx_project_client_id ON project (client_id);

CREATE TRIGGER trg_project_updated_at BEFORE UPDATE ON project FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TABLE IF NOT EXISTS deliverable (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  project_id UUID NOT NULL REFERENCES project(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  type_val TEXT NOT NULL DEFAULT 'other'::deliverable_type,
  status TEXT NOT NULL DEFAULT 'brief'::deliverable_status,
  assignee_name TEXT DEFAULT '',
  due_date TIMESTAMPTZ DEFAULT null,
  revision_count INTEGER NOT NULL DEFAULT 0,
  notes TEXT DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_deliverable_user_id ON deliverable (user_id);

CREATE INDEX idx_deliverable_project_id ON deliverable (project_id);

CREATE TRIGGER trg_deliverable_updated_at BEFORE UPDATE ON deliverable FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TABLE IF NOT EXISTS time_entry (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  project_id UUID NOT NULL REFERENCES project(id) ON DELETE CASCADE,
  deliverable_id UUID DEFAULT null REFERENCES deliverable(id) ON DELETE CASCADE,
  person_name TEXT NOT NULL,
  hours NUMERIC NOT NULL DEFAULT 0,
  billable BOOLEAN NOT NULL DEFAULT true,
  date TIMESTAMPTZ NOT NULL DEFAULT now(),
  description TEXT DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_time_entry_user_id ON time_entry (user_id);

CREATE INDEX idx_time_entry_project_id ON time_entry (project_id);

CREATE INDEX idx_time_entry_deliverable_id ON time_entry (deliverable_id);

CREATE TRIGGER trg_time_entry_updated_at BEFORE UPDATE ON time_entry FOR EACH ROW EXECUTE FUNCTION update_updated_at();

ALTER TABLE client ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Clients select own" ON client FOR SELECT TO authenticated USING (user_id = (select auth.uid()));

CREATE POLICY "Clients insert own" ON client FOR INSERT TO authenticated WITH CHECK (user_id = (select auth.uid()));

CREATE POLICY "Clients update own" ON client FOR UPDATE TO authenticated USING (user_id = (select auth.uid())) WITH CHECK (user_id = (select auth.uid()));

CREATE POLICY "Clients delete own" ON client FOR DELETE TO authenticated USING (user_id = (select auth.uid()));

ALTER TABLE project ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Projects select own" ON project FOR SELECT TO authenticated USING (user_id = (select auth.uid()));

CREATE POLICY "Projects insert own" ON project FOR INSERT TO authenticated WITH CHECK (user_id = (select auth.uid()));

CREATE POLICY "Projects update own" ON project FOR UPDATE TO authenticated USING (user_id = (select auth.uid())) WITH CHECK (user_id = (select auth.uid()));

CREATE POLICY "Projects delete own" ON project FOR DELETE TO authenticated USING (user_id = (select auth.uid()));

ALTER TABLE deliverable ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Deliverables select own" ON deliverable FOR SELECT TO authenticated USING (user_id = (select auth.uid()));

CREATE POLICY "Deliverables insert own" ON deliverable FOR INSERT TO authenticated WITH CHECK (user_id = (select auth.uid()));

CREATE POLICY "Deliverables update own" ON deliverable FOR UPDATE TO authenticated USING (user_id = (select auth.uid())) WITH CHECK (user_id = (select auth.uid()));

CREATE POLICY "Deliverables delete own" ON deliverable FOR DELETE TO authenticated USING (user_id = (select auth.uid()));

ALTER TABLE time_entry ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Time entries select own" ON time_entry FOR SELECT TO authenticated USING (user_id = (select auth.uid()));

CREATE POLICY "Time entries insert own" ON time_entry FOR INSERT TO authenticated WITH CHECK (user_id = (select auth.uid()));

CREATE POLICY "Time entries update own" ON time_entry FOR UPDATE TO authenticated USING (user_id = (select auth.uid())) WITH CHECK (user_id = (select auth.uid()));

CREATE POLICY "Time entries delete own" ON time_entry FOR DELETE TO authenticated USING (user_id = (select auth.uid()));



-- Stats function for deliverable

CREATE OR REPLACE FUNCTION get_deliverable_stats()
RETURNS TABLE(total_count bigint, avg_revision_count numeric, sum_revision_count numeric)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT
    count(*)::bigint,
    avg(revision_count)::numeric,
    sum(revision_count)::numeric
  FROM public.deliverable;
$$;