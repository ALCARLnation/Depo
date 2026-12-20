SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: le_identity; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA le_identity;


--
-- Name: agent_tokens(text); Type: FUNCTION; Schema: le_identity; Owner: -
--

CREATE FUNCTION le_identity.agent_tokens(lookup text) RETURNS bigint
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog'
    AS $$
DECLARE
  previous text := current_setting('app.lookup_key', true);
  tenant bigint;
BEGIN
  PERFORM set_config('app.lookup_key', lookup, true);
  tenant := (SELECT tenant_id FROM public.agent_tokens WHERE token_digest = lookup::text);
  PERFORM set_config('app.lookup_key', coalesce(previous, ''), true);
  RETURN tenant;
END
$$;


--
-- Name: sessions(text); Type: FUNCTION; Schema: le_identity; Owner: -
--

CREATE FUNCTION le_identity.sessions(lookup text) RETURNS bigint
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog'
    AS $$
DECLARE
  previous text := current_setting('app.lookup_key', true);
  tenant bigint;
BEGIN
  PERFORM set_config('app.lookup_key', lookup, true);
  tenant := (SELECT tenant_id FROM public.sessions WHERE id = lookup::bigint);
  PERFORM set_config('app.lookup_key', coalesce(previous, ''), true);
  RETURN tenant;
END
$$;


--
-- Name: tenants(text); Type: FUNCTION; Schema: le_identity; Owner: -
--

CREATE FUNCTION le_identity.tenants(lookup text) RETURNS bigint
    LANGUAGE plpgsql STRICT SECURITY DEFINER
    SET search_path TO 'pg_catalog'
    AS $$
DECLARE
  previous text := current_setting('app.lookup_key', true);
  tenant bigint;
BEGIN
  PERFORM set_config('app.lookup_key', lookup, true);
  tenant := (SELECT id FROM public.tenants WHERE slug = lookup::text);
  PERFORM set_config('app.lookup_key', coalesce(previous, ''), true);
  RETURN tenant;
END
$$;


--
-- Name: le_current_tenant(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.le_current_tenant() RETURNS bigint
    LANGUAGE sql STABLE
    SET search_path TO 'pg_catalog'
    AS $_$
  SELECT CASE
    WHEN current_setting('app.tenant_xid', true) = pg_current_xact_id_if_assigned()::text
     AND current_setting('app.current_tenant_id', true) ~ '^[1-9][0-9]{0,18}$'
    THEN current_setting('app.current_tenant_id', true)::bigint
  END
$_$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: active_storage_attachments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.active_storage_attachments (
    id bigint NOT NULL,
    name character varying NOT NULL,
    record_type character varying NOT NULL,
    record_id bigint NOT NULL,
    blob_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    tenant_id bigint NOT NULL,
    quote_id bigint GENERATED ALWAYS AS (
CASE
    WHEN ((record_type)::text = 'Quote'::text) THEN record_id
    ELSE NULL::bigint
END) STORED,
    artifact_id bigint GENERATED ALWAYS AS (
CASE
    WHEN ((record_type)::text = 'ProposalArtifact'::text) THEN record_id
    ELSE NULL::bigint
END) STORED,
    CONSTRAINT supported_attachment CHECK (((record_type)::text = ANY ((ARRAY['Quote'::character varying, 'ProposalArtifact'::character varying])::text[])))
);

ALTER TABLE ONLY public.active_storage_attachments FORCE ROW LEVEL SECURITY;


--
-- Name: active_storage_attachments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.active_storage_attachments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: active_storage_attachments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.active_storage_attachments_id_seq OWNED BY public.active_storage_attachments.id;


--
-- Name: active_storage_blobs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.active_storage_blobs (
    id bigint NOT NULL,
    key character varying NOT NULL,
    filename character varying NOT NULL,
    content_type character varying,
    metadata text,
    service_name character varying NOT NULL,
    byte_size bigint NOT NULL,
    checksum character varying,
    created_at timestamp(6) without time zone NOT NULL,
    tenant_id bigint NOT NULL
);

ALTER TABLE ONLY public.active_storage_blobs FORCE ROW LEVEL SECURITY;


--
-- Name: active_storage_blobs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.active_storage_blobs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: active_storage_blobs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.active_storage_blobs_id_seq OWNED BY public.active_storage_blobs.id;


--
-- Name: active_storage_variant_records; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.active_storage_variant_records (
    id bigint NOT NULL,
    blob_id bigint NOT NULL,
    variation_digest character varying NOT NULL,
    tenant_id bigint NOT NULL
);

ALTER TABLE ONLY public.active_storage_variant_records FORCE ROW LEVEL SECURITY;


--
-- Name: active_storage_variant_records_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.active_storage_variant_records_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: active_storage_variant_records_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.active_storage_variant_records_id_seq OWNED BY public.active_storage_variant_records.id;


--
-- Name: activities; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.activities (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    bid_item_id bigint NOT NULL,
    key character varying,
    description character varying NOT NULL,
    qty numeric(18,4) DEFAULT 0.0 NOT NULL,
    unit character varying DEFAULT 'EA'::character varying NOT NULL,
    calc_mode character varying DEFAULT 'production'::character varying NOT NULL,
    production_rate numeric(18,4),
    production_unit character varying,
    fleet_qty numeric(18,4),
    shift_calendar_key character varying,
    duration_hours numeric(18,4) DEFAULT 0.0 NOT NULL,
    st_hours numeric(18,4) DEFAULT 0.0 NOT NULL,
    ot_hours numeric(18,4) DEFAULT 0.0 NOT NULL,
    labor_cost numeric(18,2) DEFAULT 0.0 NOT NULL,
    equipment_cost numeric(18,2) DEFAULT 0.0 NOT NULL,
    material_cost numeric(18,2) DEFAULT 0.0 NOT NULL,
    direct_cost numeric(18,2) DEFAULT 0.0 NOT NULL,
    spread_allocation numeric(18,2) DEFAULT 0.0 NOT NULL,
    materials_lump numeric(18,2),
    assembled_from_id bigint,
    rationale_note text,
    rationale_tags jsonb DEFAULT '[]'::jsonb NOT NULL,
    "position" integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.activities FORCE ROW LEVEL SECURITY;


--
-- Name: activities_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.activities_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: activities_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.activities_id_seq OWNED BY public.activities.id;


--
-- Name: activity_resources; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.activity_resources (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    activity_id bigint NOT NULL,
    resource_id bigint,
    resource_code character varying NOT NULL,
    resource_class character varying NOT NULL,
    qty numeric(18,4) DEFAULT 1.0 NOT NULL,
    utilization_factor numeric(18,4) DEFAULT 1.0 NOT NULL,
    waste_pct numeric(18,4) DEFAULT 0.0 NOT NULL,
    qty_per_unit numeric(18,4),
    base_rate numeric(18,4) DEFAULT 0.0 NOT NULL,
    ownership_rate numeric(18,4) DEFAULT 0.0 NOT NULL,
    operating_rate numeric(18,4) DEFAULT 0.0 NOT NULL,
    standby_rate numeric(18,4) DEFAULT 0.0 NOT NULL,
    use_standby boolean DEFAULT false NOT NULL,
    rate_source_lineage character varying DEFAULT 'bid_override'::character varying NOT NULL,
    extended_cost numeric(18,2) DEFAULT 0.0 NOT NULL,
    rationale_note text,
    rationale_tags jsonb DEFAULT '[]'::jsonb NOT NULL,
    "position" integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.activity_resources FORCE ROW LEVEL SECURITY;


--
-- Name: activity_resources_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.activity_resources_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: activity_resources_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.activity_resources_id_seq OWNED BY public.activity_resources.id;


--
-- Name: agent_tokens; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.agent_tokens (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    created_by_user_id bigint NOT NULL,
    name character varying NOT NULL,
    token_digest character varying NOT NULL,
    token_prefix character varying NOT NULL,
    scopes jsonb DEFAULT '[]'::jsonb NOT NULL,
    revoked_at timestamp(6) without time zone,
    last_used_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.agent_tokens FORCE ROW LEVEL SECURITY;


--
-- Name: agent_tokens_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.agent_tokens_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: agent_tokens_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.agent_tokens_id_seq OWNED BY public.agent_tokens.id;


--
-- Name: ar_internal_metadata; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ar_internal_metadata (
    key character varying NOT NULL,
    value character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: assemblies; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.assemblies (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    kit_revision_id bigint NOT NULL,
    code character varying NOT NULL,
    description character varying NOT NULL,
    structure jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.assemblies FORCE ROW LEVEL SECURITY;


--
-- Name: assemblies_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.assemblies_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: assemblies_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.assemblies_id_seq OWNED BY public.assemblies.id;


--
-- Name: audit_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.audit_events (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    user_id bigint,
    agent_token_id bigint,
    action character varying NOT NULL,
    auditable_type character varying,
    auditable_id bigint,
    payload jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.audit_events FORCE ROW LEVEL SECURITY;


--
-- Name: audit_events_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.audit_events_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: audit_events_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.audit_events_id_seq OWNED BY public.audit_events.id;


--
-- Name: bid_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bid_items (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    bid_revision_id bigint NOT NULL,
    owner_item_no character varying NOT NULL,
    description character varying NOT NULL,
    qty numeric(18,4) DEFAULT 0.0 NOT NULL,
    unit character varying DEFAULT 'LS'::character varying NOT NULL,
    item_type character varying DEFAULT 'direct'::character varying NOT NULL,
    lump_amount numeric(18,2),
    direct_cost numeric(18,2) DEFAULT 0.0 NOT NULL,
    spread_allocation numeric(18,2) DEFAULT 0.0 NOT NULL,
    balanced_unit_price numeric(18,4),
    sold_unit_price numeric(18,4),
    "position" integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.bid_items FORCE ROW LEVEL SECURITY;


--
-- Name: bid_items_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.bid_items_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: bid_items_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.bid_items_id_seq OWNED BY public.bid_items.id;


--
-- Name: bid_revisions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bid_revisions (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    bid_id bigint NOT NULL,
    kit_revision_id bigint,
    revision_number integer DEFAULT 1 NOT NULL,
    status character varying DEFAULT 'draft'::character varying NOT NULL,
    markup_pct numeric(18,4) DEFAULT 0.0 NOT NULL,
    spread_method character varying DEFAULT 'pro_rata_cost'::character varying NOT NULL,
    burden_snapshot jsonb DEFAULT '{}'::jsonb NOT NULL,
    bond_tiers jsonb DEFAULT '[]'::jsonb NOT NULL,
    shift_calendars jsonb DEFAULT '{}'::jsonb NOT NULL,
    frozen_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    profit_pct numeric(18,4) DEFAULT 0.0 NOT NULL,
    tax_pct numeric(18,4) DEFAULT 0.0 NOT NULL
);

ALTER TABLE ONLY public.bid_revisions FORCE ROW LEVEL SECURITY;


--
-- Name: bid_revisions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.bid_revisions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: bid_revisions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.bid_revisions_id_seq OWNED BY public.bid_revisions.id;


--
-- Name: bid_summaries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bid_summaries (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    bid_revision_id bigint NOT NULL,
    direct_cost numeric(18,2) DEFAULT 0.0 NOT NULL,
    indirect_cost numeric(18,2) DEFAULT 0.0 NOT NULL,
    markup_total numeric(18,2) DEFAULT 0.0 NOT NULL,
    bond_cost numeric(18,2) DEFAULT 0.0 NOT NULL,
    tax_cost numeric(18,2) DEFAULT 0.0 NOT NULL,
    unbalanced_adjustments numeric(18,2) DEFAULT 0.0 NOT NULL,
    subtotal_pre_bond numeric(18,2) DEFAULT 0.0 NOT NULL,
    total_bid_price numeric(18,2) DEFAULT 0.0 NOT NULL,
    margin_pct numeric(18,4),
    strategy_notes text,
    unbalance_rationale text,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    proposal_inclusions text,
    proposal_exclusions text,
    proposal_clarifications text,
    profit_total numeric(18,2) DEFAULT 0.0 NOT NULL
);

ALTER TABLE ONLY public.bid_summaries FORCE ROW LEVEL SECURITY;


--
-- Name: bid_summaries_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.bid_summaries_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: bid_summaries_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.bid_summaries_id_seq OWNED BY public.bid_summaries.id;


--
-- Name: bids; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bids (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    name character varying NOT NULL,
    project_code character varying,
    status character varying DEFAULT 'open'::character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.bids FORCE ROW LEVEL SECURITY;


--
-- Name: bids_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.bids_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: bids_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.bids_id_seq OWNED BY public.bids.id;


--
-- Name: burden_tables; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.burden_tables (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    kit_revision_id bigint NOT NULL,
    code character varying NOT NULL,
    description character varying,
    payroll_tax_pct numeric(18,4) DEFAULT 0.0 NOT NULL,
    workers_comp_pct numeric(18,4) DEFAULT 0.0 NOT NULL,
    union_fringe_per_hr numeric(18,4) DEFAULT 0.0 NOT NULL,
    ot_multiplier numeric(18,4) DEFAULT 1.5 NOT NULL,
    dt_multiplier numeric(18,4) DEFAULT 2.0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.burden_tables FORCE ROW LEVEL SECURITY;


--
-- Name: burden_tables_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.burden_tables_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: burden_tables_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.burden_tables_id_seq OWNED BY public.burden_tables.id;


--
-- Name: cost_codes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cost_codes (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    kit_revision_id bigint NOT NULL,
    code character varying NOT NULL,
    description character varying NOT NULL,
    cost_class character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.cost_codes FORCE ROW LEVEL SECURITY;


--
-- Name: cost_codes_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.cost_codes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: cost_codes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.cost_codes_id_seq OWNED BY public.cost_codes.id;


--
-- Name: crew_members; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.crew_members (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    crew_id bigint NOT NULL,
    resource_id bigint NOT NULL,
    qty numeric(18,4) DEFAULT 1.0 NOT NULL,
    utilization_factor numeric(18,4) DEFAULT 1.0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.crew_members FORCE ROW LEVEL SECURITY;


--
-- Name: crew_members_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.crew_members_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: crew_members_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.crew_members_id_seq OWNED BY public.crew_members.id;


--
-- Name: crews; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.crews (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    kit_revision_id bigint NOT NULL,
    default_shift_calendar_id bigint,
    code character varying NOT NULL,
    description character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.crews FORCE ROW LEVEL SECURITY;


--
-- Name: crews_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.crews_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: crews_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.crews_id_seq OWNED BY public.crews.id;


--
-- Name: estimate_assist_runs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.estimate_assist_runs (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    bid_revision_id bigint NOT NULL,
    requested_by_id bigint NOT NULL,
    run_type character varying NOT NULL,
    status character varying DEFAULT 'pending'::character varying NOT NULL,
    input jsonb DEFAULT '{}'::jsonb NOT NULL,
    suggestions jsonb DEFAULT '[]'::jsonb NOT NULL,
    error_message text,
    started_at timestamp(6) without time zone,
    completed_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.estimate_assist_runs FORCE ROW LEVEL SECURITY;


--
-- Name: estimate_assist_runs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.estimate_assist_runs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: estimate_assist_runs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.estimate_assist_runs_id_seq OWNED BY public.estimate_assist_runs.id;


--
-- Name: formula_rules; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.formula_rules (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    kit_revision_id bigint NOT NULL,
    code character varying NOT NULL,
    rule_type character varying NOT NULL,
    description character varying,
    expression text NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.formula_rules FORCE ROW LEVEL SECURITY;


--
-- Name: formula_rules_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.formula_rules_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: formula_rules_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.formula_rules_id_seq OWNED BY public.formula_rules.id;


--
-- Name: kit_change_proposals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.kit_change_proposals (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    base_kit_revision_id bigint NOT NULL,
    resulting_kit_revision_id bigint,
    author_type character varying DEFAULT 'user'::character varying NOT NULL,
    author_user_id bigint,
    status character varying DEFAULT 'open'::character varying NOT NULL,
    title character varying NOT NULL,
    rationale text NOT NULL,
    evidence_refs jsonb DEFAULT '[]'::jsonb NOT NULL,
    diff_set jsonb DEFAULT '[]'::jsonb NOT NULL,
    reviewed_at timestamp(6) without time zone,
    reviewed_by_id bigint,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.kit_change_proposals FORCE ROW LEVEL SECURITY;


--
-- Name: kit_change_proposals_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.kit_change_proposals_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: kit_change_proposals_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.kit_change_proposals_id_seq OWNED BY public.kit_change_proposals.id;


--
-- Name: kit_revisions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.kit_revisions (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    version integer NOT NULL,
    status character varying DEFAULT 'draft'::character varying NOT NULL,
    label character varying,
    snapshot jsonb DEFAULT '{}'::jsonb NOT NULL,
    ops_log jsonb DEFAULT '[]'::jsonb NOT NULL,
    published_at timestamp(6) without time zone,
    published_by_id bigint,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.kit_revisions FORCE ROW LEVEL SECURITY;


--
-- Name: kit_revisions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.kit_revisions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: kit_revisions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.kit_revisions_id_seq OWNED BY public.kit_revisions.id;


--
-- Name: kit_upgrade_offers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.kit_upgrade_offers (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    bid_revision_id bigint NOT NULL,
    from_kit_revision_id bigint NOT NULL,
    to_kit_revision_id bigint NOT NULL,
    offered_by_id bigint NOT NULL,
    resolved_by_id bigint,
    status character varying DEFAULT 'pending'::character varying NOT NULL,
    impact_preview jsonb DEFAULT '{}'::jsonb NOT NULL,
    resolved_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.kit_upgrade_offers FORCE ROW LEVEL SECURITY;


--
-- Name: kit_upgrade_offers_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.kit_upgrade_offers_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: kit_upgrade_offers_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.kit_upgrade_offers_id_seq OWNED BY public.kit_upgrade_offers.id;


--
-- Name: proposal_artifacts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.proposal_artifacts (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    bid_revision_id bigint NOT NULL,
    proposal_template_id bigint NOT NULL,
    template_version integer NOT NULL,
    rendered_html text NOT NULL,
    data_snapshot jsonb DEFAULT '{}'::jsonb NOT NULL,
    generated_at timestamp(6) without time zone NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.proposal_artifacts FORCE ROW LEVEL SECURITY;


--
-- Name: proposal_artifacts_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.proposal_artifacts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: proposal_artifacts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.proposal_artifacts_id_seq OWNED BY public.proposal_artifacts.id;


--
-- Name: proposal_templates; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.proposal_templates (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    kit_revision_id bigint NOT NULL,
    code character varying NOT NULL,
    name character varying NOT NULL,
    template_version integer DEFAULT 1 NOT NULL,
    body_html text DEFAULT ''::text NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.proposal_templates FORCE ROW LEVEL SECURITY;


--
-- Name: proposal_templates_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.proposal_templates_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: proposal_templates_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.proposal_templates_id_seq OWNED BY public.proposal_templates.id;


--
-- Name: quote_packages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.quote_packages (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    bid_revision_id bigint NOT NULL,
    name character varying NOT NULL,
    scope_description character varying,
    due_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.quote_packages FORCE ROW LEVEL SECURITY;


--
-- Name: quote_packages_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.quote_packages_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: quote_packages_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.quote_packages_id_seq OWNED BY public.quote_packages.id;


--
-- Name: quotes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.quotes (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    bid_revision_id bigint NOT NULL,
    vendor_name character varying NOT NULL,
    amount numeric(18,2) DEFAULT 0.0 NOT NULL,
    status character varying DEFAULT 'received'::character varying NOT NULL,
    replaces_self_perform boolean DEFAULT false NOT NULL,
    decision_reason text,
    scope_links jsonb DEFAULT '[]'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    quote_package_id bigint,
    notes text,
    valid_until date
);

ALTER TABLE ONLY public.quotes FORCE ROW LEVEL SECURITY;


--
-- Name: quotes_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.quotes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: quotes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.quotes_id_seq OWNED BY public.quotes.id;


--
-- Name: resources; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.resources (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    kit_revision_id bigint NOT NULL,
    burden_table_id bigint,
    code character varying NOT NULL,
    description character varying NOT NULL,
    resource_class character varying NOT NULL,
    unit character varying DEFAULT 'HR'::character varying NOT NULL,
    base_rate numeric(18,4) DEFAULT 0.0 NOT NULL,
    operating_rate numeric(18,4) DEFAULT 0.0 NOT NULL,
    ownership_rate numeric(18,4) DEFAULT 0.0 NOT NULL,
    standby_rate numeric(18,4) DEFAULT 0.0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.resources FORCE ROW LEVEL SECURITY;


--
-- Name: resources_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.resources_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: resources_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.resources_id_seq OWNED BY public.resources.id;


--
-- Name: schema_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.schema_migrations (
    version character varying NOT NULL
);


--
-- Name: sessions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sessions (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    ip_address character varying,
    user_agent character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    tenant_id bigint NOT NULL
);

ALTER TABLE ONLY public.sessions FORCE ROW LEVEL SECURITY;


--
-- Name: sessions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.sessions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: sessions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.sessions_id_seq OWNED BY public.sessions.id;


--
-- Name: shift_calendars; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.shift_calendars (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    kit_revision_id bigint NOT NULL,
    code character varying NOT NULL,
    description character varying,
    default_shift_hrs numeric(18,4) DEFAULT 8.0 NOT NULL,
    st_hrs_per_shift numeric(18,4) DEFAULT 8.0 NOT NULL,
    ot_hrs_per_shift numeric(18,4) DEFAULT 0.0 NOT NULL,
    days_per_week integer DEFAULT 5 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.shift_calendars FORCE ROW LEVEL SECURITY;


--
-- Name: shift_calendars_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.shift_calendars_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: shift_calendars_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.shift_calendars_id_seq OWNED BY public.shift_calendars.id;


--
-- Name: spread_allocations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.spread_allocations (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    bid_revision_id bigint NOT NULL,
    source_bid_item_id bigint NOT NULL,
    method character varying DEFAULT 'pro_rata_cost'::character varying NOT NULL,
    amount numeric(18,2) DEFAULT 0.0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.spread_allocations FORCE ROW LEVEL SECURITY;


--
-- Name: spread_allocations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.spread_allocations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: spread_allocations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.spread_allocations_id_seq OWNED BY public.spread_allocations.id;


--
-- Name: tenants; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tenants (
    id bigint NOT NULL,
    name character varying NOT NULL,
    slug character varying NOT NULL,
    agent_connector_enabled boolean DEFAULT false NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.tenants FORCE ROW LEVEL SECURITY;


--
-- Name: tenants_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.tenants_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: tenants_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.tenants_id_seq OWNED BY public.tenants.id;


--
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    name character varying NOT NULL,
    email_address character varying NOT NULL,
    password_digest character varying NOT NULL,
    role character varying DEFAULT 'estimator'::character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    otp_secret character varying,
    otp_enabled_at timestamp(6) without time zone
);

ALTER TABLE ONLY public.users FORCE ROW LEVEL SECURITY;


--
-- Name: users_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.users_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: users_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.users_id_seq OWNED BY public.users.id;


--
-- Name: workspace_profiles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.workspace_profiles (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    scope character varying NOT NULL,
    division_key character varying,
    user_id bigint,
    settings jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.workspace_profiles FORCE ROW LEVEL SECURITY;


--
-- Name: workspace_profiles_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.workspace_profiles_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: workspace_profiles_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.workspace_profiles_id_seq OWNED BY public.workspace_profiles.id;


--
-- Name: active_storage_attachments id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_attachments ALTER COLUMN id SET DEFAULT nextval('public.active_storage_attachments_id_seq'::regclass);


--
-- Name: active_storage_blobs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_blobs ALTER COLUMN id SET DEFAULT nextval('public.active_storage_blobs_id_seq'::regclass);


--
-- Name: active_storage_variant_records id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_variant_records ALTER COLUMN id SET DEFAULT nextval('public.active_storage_variant_records_id_seq'::regclass);


--
-- Name: activities id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activities ALTER COLUMN id SET DEFAULT nextval('public.activities_id_seq'::regclass);


--
-- Name: activity_resources id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activity_resources ALTER COLUMN id SET DEFAULT nextval('public.activity_resources_id_seq'::regclass);


--
-- Name: agent_tokens id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agent_tokens ALTER COLUMN id SET DEFAULT nextval('public.agent_tokens_id_seq'::regclass);


--
-- Name: assemblies id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.assemblies ALTER COLUMN id SET DEFAULT nextval('public.assemblies_id_seq'::regclass);


--
-- Name: audit_events id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_events ALTER COLUMN id SET DEFAULT nextval('public.audit_events_id_seq'::regclass);


--
-- Name: bid_items id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bid_items ALTER COLUMN id SET DEFAULT nextval('public.bid_items_id_seq'::regclass);


--
-- Name: bid_revisions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bid_revisions ALTER COLUMN id SET DEFAULT nextval('public.bid_revisions_id_seq'::regclass);


--
-- Name: bid_summaries id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bid_summaries ALTER COLUMN id SET DEFAULT nextval('public.bid_summaries_id_seq'::regclass);


--
-- Name: bids id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bids ALTER COLUMN id SET DEFAULT nextval('public.bids_id_seq'::regclass);


--
-- Name: burden_tables id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.burden_tables ALTER COLUMN id SET DEFAULT nextval('public.burden_tables_id_seq'::regclass);


--
-- Name: cost_codes id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cost_codes ALTER COLUMN id SET DEFAULT nextval('public.cost_codes_id_seq'::regclass);


--
-- Name: crew_members id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crew_members ALTER COLUMN id SET DEFAULT nextval('public.crew_members_id_seq'::regclass);


--
-- Name: crews id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crews ALTER COLUMN id SET DEFAULT nextval('public.crews_id_seq'::regclass);


--
-- Name: estimate_assist_runs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.estimate_assist_runs ALTER COLUMN id SET DEFAULT nextval('public.estimate_assist_runs_id_seq'::regclass);


--
-- Name: formula_rules id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.formula_rules ALTER COLUMN id SET DEFAULT nextval('public.formula_rules_id_seq'::regclass);


--
-- Name: kit_change_proposals id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_change_proposals ALTER COLUMN id SET DEFAULT nextval('public.kit_change_proposals_id_seq'::regclass);


--
-- Name: kit_revisions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_revisions ALTER COLUMN id SET DEFAULT nextval('public.kit_revisions_id_seq'::regclass);


--
-- Name: kit_upgrade_offers id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_upgrade_offers ALTER COLUMN id SET DEFAULT nextval('public.kit_upgrade_offers_id_seq'::regclass);


--
-- Name: proposal_artifacts id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proposal_artifacts ALTER COLUMN id SET DEFAULT nextval('public.proposal_artifacts_id_seq'::regclass);


--
-- Name: proposal_templates id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proposal_templates ALTER COLUMN id SET DEFAULT nextval('public.proposal_templates_id_seq'::regclass);


--
-- Name: quote_packages id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quote_packages ALTER COLUMN id SET DEFAULT nextval('public.quote_packages_id_seq'::regclass);


--
-- Name: quotes id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quotes ALTER COLUMN id SET DEFAULT nextval('public.quotes_id_seq'::regclass);


--
-- Name: resources id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resources ALTER COLUMN id SET DEFAULT nextval('public.resources_id_seq'::regclass);


--
-- Name: sessions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessions ALTER COLUMN id SET DEFAULT nextval('public.sessions_id_seq'::regclass);


--
-- Name: shift_calendars id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.shift_calendars ALTER COLUMN id SET DEFAULT nextval('public.shift_calendars_id_seq'::regclass);


--
-- Name: spread_allocations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.spread_allocations ALTER COLUMN id SET DEFAULT nextval('public.spread_allocations_id_seq'::regclass);


--
-- Name: tenants id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenants ALTER COLUMN id SET DEFAULT nextval('public.tenants_id_seq'::regclass);


--
-- Name: users id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users ALTER COLUMN id SET DEFAULT nextval('public.users_id_seq'::regclass);


--
-- Name: workspace_profiles id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.workspace_profiles ALTER COLUMN id SET DEFAULT nextval('public.workspace_profiles_id_seq'::regclass);


--
-- Name: active_storage_attachments active_storage_attachments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_attachments
    ADD CONSTRAINT active_storage_attachments_pkey PRIMARY KEY (id);


--
-- Name: active_storage_blobs active_storage_blobs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_blobs
    ADD CONSTRAINT active_storage_blobs_pkey PRIMARY KEY (id);


--
-- Name: active_storage_variant_records active_storage_variant_records_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_variant_records
    ADD CONSTRAINT active_storage_variant_records_pkey PRIMARY KEY (id);


--
-- Name: activities activities_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activities
    ADD CONSTRAINT activities_pkey PRIMARY KEY (id);


--
-- Name: activity_resources activity_resources_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activity_resources
    ADD CONSTRAINT activity_resources_pkey PRIMARY KEY (id);


--
-- Name: agent_tokens agent_tokens_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agent_tokens
    ADD CONSTRAINT agent_tokens_pkey PRIMARY KEY (id);


--
-- Name: ar_internal_metadata ar_internal_metadata_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ar_internal_metadata
    ADD CONSTRAINT ar_internal_metadata_pkey PRIMARY KEY (key);


--
-- Name: assemblies assemblies_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.assemblies
    ADD CONSTRAINT assemblies_pkey PRIMARY KEY (id);


--
-- Name: audit_events audit_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_events
    ADD CONSTRAINT audit_events_pkey PRIMARY KEY (id);


--
-- Name: bid_items bid_items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bid_items
    ADD CONSTRAINT bid_items_pkey PRIMARY KEY (id);


--
-- Name: bid_revisions bid_revisions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bid_revisions
    ADD CONSTRAINT bid_revisions_pkey PRIMARY KEY (id);


--
-- Name: bid_summaries bid_summaries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bid_summaries
    ADD CONSTRAINT bid_summaries_pkey PRIMARY KEY (id);


--
-- Name: bids bids_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bids
    ADD CONSTRAINT bids_pkey PRIMARY KEY (id);


--
-- Name: burden_tables burden_tables_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.burden_tables
    ADD CONSTRAINT burden_tables_pkey PRIMARY KEY (id);


--
-- Name: cost_codes cost_codes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cost_codes
    ADD CONSTRAINT cost_codes_pkey PRIMARY KEY (id);


--
-- Name: crew_members crew_members_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crew_members
    ADD CONSTRAINT crew_members_pkey PRIMARY KEY (id);


--
-- Name: crews crews_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crews
    ADD CONSTRAINT crews_pkey PRIMARY KEY (id);


--
-- Name: estimate_assist_runs estimate_assist_runs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.estimate_assist_runs
    ADD CONSTRAINT estimate_assist_runs_pkey PRIMARY KEY (id);


--
-- Name: formula_rules formula_rules_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.formula_rules
    ADD CONSTRAINT formula_rules_pkey PRIMARY KEY (id);


--
-- Name: kit_change_proposals kit_change_proposals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_change_proposals
    ADD CONSTRAINT kit_change_proposals_pkey PRIMARY KEY (id);


--
-- Name: kit_revisions kit_revisions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_revisions
    ADD CONSTRAINT kit_revisions_pkey PRIMARY KEY (id);


--
-- Name: kit_upgrade_offers kit_upgrade_offers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_upgrade_offers
    ADD CONSTRAINT kit_upgrade_offers_pkey PRIMARY KEY (id);


--
-- Name: proposal_artifacts proposal_artifacts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proposal_artifacts
    ADD CONSTRAINT proposal_artifacts_pkey PRIMARY KEY (id);


--
-- Name: proposal_templates proposal_templates_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proposal_templates
    ADD CONSTRAINT proposal_templates_pkey PRIMARY KEY (id);


--
-- Name: quote_packages quote_packages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quote_packages
    ADD CONSTRAINT quote_packages_pkey PRIMARY KEY (id);


--
-- Name: quotes quotes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quotes
    ADD CONSTRAINT quotes_pkey PRIMARY KEY (id);


--
-- Name: resources resources_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resources
    ADD CONSTRAINT resources_pkey PRIMARY KEY (id);


--
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (version);


--
-- Name: sessions sessions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT sessions_pkey PRIMARY KEY (id);


--
-- Name: shift_calendars shift_calendars_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.shift_calendars
    ADD CONSTRAINT shift_calendars_pkey PRIMARY KEY (id);


--
-- Name: spread_allocations spread_allocations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.spread_allocations
    ADD CONSTRAINT spread_allocations_pkey PRIMARY KEY (id);


--
-- Name: tenants tenants_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenants
    ADD CONSTRAINT tenants_pkey PRIMARY KEY (id);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: workspace_profiles workspace_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.workspace_profiles
    ADD CONSTRAINT workspace_profiles_pkey PRIMARY KEY (id);


--
-- Name: index_active_storage_attachments_on_blob_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_active_storage_attachments_on_blob_id ON public.active_storage_attachments USING btree (blob_id);


--
-- Name: index_active_storage_attachments_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_active_storage_attachments_uniqueness ON public.active_storage_attachments USING btree (record_type, record_id, name, blob_id);


--
-- Name: index_active_storage_blobs_on_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_active_storage_blobs_on_key ON public.active_storage_blobs USING btree (key);


--
-- Name: index_active_storage_variant_records_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_active_storage_variant_records_uniqueness ON public.active_storage_variant_records USING btree (blob_id, variation_digest);


--
-- Name: index_activities_on_bid_item_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_activities_on_bid_item_id ON public.activities USING btree (bid_item_id);


--
-- Name: index_activities_on_bid_item_id_and_key; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_activities_on_bid_item_id_and_key ON public.activities USING btree (bid_item_id, key);


--
-- Name: index_activities_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_activities_on_tenant_id ON public.activities USING btree (tenant_id);


--
-- Name: index_activity_resources_on_activity_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_activity_resources_on_activity_id ON public.activity_resources USING btree (activity_id);


--
-- Name: index_activity_resources_on_resource_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_activity_resources_on_resource_id ON public.activity_resources USING btree (resource_id);


--
-- Name: index_activity_resources_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_activity_resources_on_tenant_id ON public.activity_resources USING btree (tenant_id);


--
-- Name: index_agent_tokens_on_created_by_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_agent_tokens_on_created_by_user_id ON public.agent_tokens USING btree (created_by_user_id);


--
-- Name: index_agent_tokens_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_agent_tokens_on_tenant_id ON public.agent_tokens USING btree (tenant_id);


--
-- Name: index_agent_tokens_on_tenant_id_and_token_prefix; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_agent_tokens_on_tenant_id_and_token_prefix ON public.agent_tokens USING btree (tenant_id, token_prefix);


--
-- Name: index_agent_tokens_on_token_digest; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_agent_tokens_on_token_digest ON public.agent_tokens USING btree (token_digest);


--
-- Name: index_assemblies_on_kit_revision_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_assemblies_on_kit_revision_id ON public.assemblies USING btree (kit_revision_id);


--
-- Name: index_assemblies_on_kit_revision_id_and_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_assemblies_on_kit_revision_id_and_code ON public.assemblies USING btree (kit_revision_id, code);


--
-- Name: index_assemblies_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_assemblies_on_tenant_id ON public.assemblies USING btree (tenant_id);


--
-- Name: index_audit_events_on_auditable_type_and_auditable_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_audit_events_on_auditable_type_and_auditable_id ON public.audit_events USING btree (auditable_type, auditable_id);


--
-- Name: index_audit_events_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_audit_events_on_tenant_id ON public.audit_events USING btree (tenant_id);


--
-- Name: index_audit_events_on_tenant_id_and_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_audit_events_on_tenant_id_and_created_at ON public.audit_events USING btree (tenant_id, created_at);


--
-- Name: index_audit_events_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_audit_events_on_user_id ON public.audit_events USING btree (user_id);


--
-- Name: index_bid_items_on_bid_revision_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bid_items_on_bid_revision_id ON public.bid_items USING btree (bid_revision_id);


--
-- Name: index_bid_items_on_bid_revision_id_and_owner_item_no; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bid_items_on_bid_revision_id_and_owner_item_no ON public.bid_items USING btree (bid_revision_id, owner_item_no);


--
-- Name: index_bid_items_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bid_items_on_tenant_id ON public.bid_items USING btree (tenant_id);


--
-- Name: index_bid_revisions_on_bid_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bid_revisions_on_bid_id ON public.bid_revisions USING btree (bid_id);


--
-- Name: index_bid_revisions_on_bid_id_and_revision_number; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_bid_revisions_on_bid_id_and_revision_number ON public.bid_revisions USING btree (bid_id, revision_number);


--
-- Name: index_bid_revisions_on_kit_revision_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bid_revisions_on_kit_revision_id ON public.bid_revisions USING btree (kit_revision_id);


--
-- Name: index_bid_revisions_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bid_revisions_on_tenant_id ON public.bid_revisions USING btree (tenant_id);


--
-- Name: index_bid_summaries_on_bid_revision_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_bid_summaries_on_bid_revision_id ON public.bid_summaries USING btree (bid_revision_id);


--
-- Name: index_bid_summaries_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bid_summaries_on_tenant_id ON public.bid_summaries USING btree (tenant_id);


--
-- Name: index_bids_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bids_on_tenant_id ON public.bids USING btree (tenant_id);


--
-- Name: index_bids_on_tenant_id_and_name; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bids_on_tenant_id_and_name ON public.bids USING btree (tenant_id, name);


--
-- Name: index_burden_tables_on_kit_revision_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_burden_tables_on_kit_revision_id ON public.burden_tables USING btree (kit_revision_id);


--
-- Name: index_burden_tables_on_kit_revision_id_and_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_burden_tables_on_kit_revision_id_and_code ON public.burden_tables USING btree (kit_revision_id, code);


--
-- Name: index_burden_tables_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_burden_tables_on_tenant_id ON public.burden_tables USING btree (tenant_id);


--
-- Name: index_cost_codes_on_kit_revision_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_cost_codes_on_kit_revision_id ON public.cost_codes USING btree (kit_revision_id);


--
-- Name: index_cost_codes_on_kit_revision_id_and_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_cost_codes_on_kit_revision_id_and_code ON public.cost_codes USING btree (kit_revision_id, code);


--
-- Name: index_cost_codes_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_cost_codes_on_tenant_id ON public.cost_codes USING btree (tenant_id);


--
-- Name: index_crew_members_on_crew_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_crew_members_on_crew_id ON public.crew_members USING btree (crew_id);


--
-- Name: index_crew_members_on_resource_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_crew_members_on_resource_id ON public.crew_members USING btree (resource_id);


--
-- Name: index_crew_members_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_crew_members_on_tenant_id ON public.crew_members USING btree (tenant_id);


--
-- Name: index_crews_on_default_shift_calendar_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_crews_on_default_shift_calendar_id ON public.crews USING btree (default_shift_calendar_id);


--
-- Name: index_crews_on_kit_revision_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_crews_on_kit_revision_id ON public.crews USING btree (kit_revision_id);


--
-- Name: index_crews_on_kit_revision_id_and_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_crews_on_kit_revision_id_and_code ON public.crews USING btree (kit_revision_id, code);


--
-- Name: index_crews_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_crews_on_tenant_id ON public.crews USING btree (tenant_id);


--
-- Name: index_estimate_assist_runs_on_bid_revision_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_estimate_assist_runs_on_bid_revision_id ON public.estimate_assist_runs USING btree (bid_revision_id);


--
-- Name: index_estimate_assist_runs_on_requested_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_estimate_assist_runs_on_requested_by_id ON public.estimate_assist_runs USING btree (requested_by_id);


--
-- Name: index_estimate_assist_runs_on_tenant_bid_created; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_estimate_assist_runs_on_tenant_bid_created ON public.estimate_assist_runs USING btree (tenant_id, bid_revision_id, created_at);


--
-- Name: index_estimate_assist_runs_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_estimate_assist_runs_on_tenant_id ON public.estimate_assist_runs USING btree (tenant_id);


--
-- Name: index_estimate_assist_runs_on_tenant_id_and_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_estimate_assist_runs_on_tenant_id_and_status ON public.estimate_assist_runs USING btree (tenant_id, status);


--
-- Name: index_formula_rules_on_kit_revision_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_formula_rules_on_kit_revision_id ON public.formula_rules USING btree (kit_revision_id);


--
-- Name: index_formula_rules_on_kit_revision_id_and_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_formula_rules_on_kit_revision_id_and_code ON public.formula_rules USING btree (kit_revision_id, code);


--
-- Name: index_formula_rules_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_formula_rules_on_tenant_id ON public.formula_rules USING btree (tenant_id);


--
-- Name: index_kit_change_proposals_on_author_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_kit_change_proposals_on_author_user_id ON public.kit_change_proposals USING btree (author_user_id);


--
-- Name: index_kit_change_proposals_on_base_kit_revision_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_kit_change_proposals_on_base_kit_revision_id ON public.kit_change_proposals USING btree (base_kit_revision_id);


--
-- Name: index_kit_change_proposals_on_resulting_kit_revision_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_kit_change_proposals_on_resulting_kit_revision_id ON public.kit_change_proposals USING btree (resulting_kit_revision_id);


--
-- Name: index_kit_change_proposals_on_reviewed_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_kit_change_proposals_on_reviewed_by_id ON public.kit_change_proposals USING btree (reviewed_by_id);


--
-- Name: index_kit_change_proposals_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_kit_change_proposals_on_tenant_id ON public.kit_change_proposals USING btree (tenant_id);


--
-- Name: index_kit_change_proposals_on_tenant_id_and_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_kit_change_proposals_on_tenant_id_and_status ON public.kit_change_proposals USING btree (tenant_id, status);


--
-- Name: index_kit_revisions_on_published_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_kit_revisions_on_published_by_id ON public.kit_revisions USING btree (published_by_id);


--
-- Name: index_kit_revisions_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_kit_revisions_on_tenant_id ON public.kit_revisions USING btree (tenant_id);


--
-- Name: index_kit_revisions_on_tenant_id_and_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_kit_revisions_on_tenant_id_and_status ON public.kit_revisions USING btree (tenant_id, status);


--
-- Name: index_kit_revisions_on_tenant_id_and_version; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_kit_revisions_on_tenant_id_and_version ON public.kit_revisions USING btree (tenant_id, version);


--
-- Name: index_kit_upgrade_offers_on_bid_revision_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_kit_upgrade_offers_on_bid_revision_id ON public.kit_upgrade_offers USING btree (bid_revision_id);


--
-- Name: index_kit_upgrade_offers_on_from_kit_revision_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_kit_upgrade_offers_on_from_kit_revision_id ON public.kit_upgrade_offers USING btree (from_kit_revision_id);


--
-- Name: index_kit_upgrade_offers_on_offered_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_kit_upgrade_offers_on_offered_by_id ON public.kit_upgrade_offers USING btree (offered_by_id);


--
-- Name: index_kit_upgrade_offers_on_resolved_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_kit_upgrade_offers_on_resolved_by_id ON public.kit_upgrade_offers USING btree (resolved_by_id);


--
-- Name: index_kit_upgrade_offers_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_kit_upgrade_offers_on_tenant_id ON public.kit_upgrade_offers USING btree (tenant_id);


--
-- Name: index_kit_upgrade_offers_on_tenant_revision_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_kit_upgrade_offers_on_tenant_revision_status ON public.kit_upgrade_offers USING btree (tenant_id, bid_revision_id, status);


--
-- Name: index_kit_upgrade_offers_on_to_kit_revision_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_kit_upgrade_offers_on_to_kit_revision_id ON public.kit_upgrade_offers USING btree (to_kit_revision_id);


--
-- Name: index_proposal_artifacts_on_bid_revision_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_proposal_artifacts_on_bid_revision_id ON public.proposal_artifacts USING btree (bid_revision_id);


--
-- Name: index_proposal_artifacts_on_proposal_template_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_proposal_artifacts_on_proposal_template_id ON public.proposal_artifacts USING btree (proposal_template_id);


--
-- Name: index_proposal_artifacts_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_proposal_artifacts_on_tenant_id ON public.proposal_artifacts USING btree (tenant_id);


--
-- Name: index_proposal_templates_on_kit_revision_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_proposal_templates_on_kit_revision_id ON public.proposal_templates USING btree (kit_revision_id);


--
-- Name: index_proposal_templates_on_kit_revision_id_and_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_proposal_templates_on_kit_revision_id_and_code ON public.proposal_templates USING btree (kit_revision_id, code);


--
-- Name: index_proposal_templates_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_proposal_templates_on_tenant_id ON public.proposal_templates USING btree (tenant_id);


--
-- Name: index_quote_packages_on_bid_revision_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_quote_packages_on_bid_revision_id ON public.quote_packages USING btree (bid_revision_id);


--
-- Name: index_quote_packages_on_bid_revision_id_and_name; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_quote_packages_on_bid_revision_id_and_name ON public.quote_packages USING btree (bid_revision_id, name);


--
-- Name: index_quote_packages_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_quote_packages_on_tenant_id ON public.quote_packages USING btree (tenant_id);


--
-- Name: index_quotes_on_bid_revision_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_quotes_on_bid_revision_id ON public.quotes USING btree (bid_revision_id);


--
-- Name: index_quotes_on_quote_package_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_quotes_on_quote_package_id ON public.quotes USING btree (quote_package_id);


--
-- Name: index_quotes_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_quotes_on_tenant_id ON public.quotes USING btree (tenant_id);


--
-- Name: index_resources_on_burden_table_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_resources_on_burden_table_id ON public.resources USING btree (burden_table_id);


--
-- Name: index_resources_on_kit_revision_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_resources_on_kit_revision_id ON public.resources USING btree (kit_revision_id);


--
-- Name: index_resources_on_kit_revision_id_and_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_resources_on_kit_revision_id_and_code ON public.resources USING btree (kit_revision_id, code);


--
-- Name: index_resources_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_resources_on_tenant_id ON public.resources USING btree (tenant_id);


--
-- Name: index_sessions_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_sessions_on_user_id ON public.sessions USING btree (user_id);


--
-- Name: index_shift_calendars_on_kit_revision_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_shift_calendars_on_kit_revision_id ON public.shift_calendars USING btree (kit_revision_id);


--
-- Name: index_shift_calendars_on_kit_revision_id_and_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_shift_calendars_on_kit_revision_id_and_code ON public.shift_calendars USING btree (kit_revision_id, code);


--
-- Name: index_shift_calendars_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_shift_calendars_on_tenant_id ON public.shift_calendars USING btree (tenant_id);


--
-- Name: index_spread_allocations_on_bid_revision_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_spread_allocations_on_bid_revision_id ON public.spread_allocations USING btree (bid_revision_id);


--
-- Name: index_spread_allocations_on_source_bid_item_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_spread_allocations_on_source_bid_item_id ON public.spread_allocations USING btree (source_bid_item_id);


--
-- Name: index_spread_allocations_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_spread_allocations_on_tenant_id ON public.spread_allocations USING btree (tenant_id);


--
-- Name: index_tenants_on_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_tenants_on_slug ON public.tenants USING btree (slug);


--
-- Name: index_users_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_users_on_tenant_id ON public.users USING btree (tenant_id);


--
-- Name: index_users_on_tenant_id_and_email_address; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_tenant_id_and_email_address ON public.users USING btree (tenant_id, email_address);


--
-- Name: index_workspace_profiles_on_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_workspace_profiles_on_tenant_id ON public.workspace_profiles USING btree (tenant_id);


--
-- Name: index_workspace_profiles_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_workspace_profiles_on_user_id ON public.workspace_profiles USING btree (user_id);


--
-- Name: index_workspace_profiles_unique_scope; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_workspace_profiles_unique_scope ON public.workspace_profiles USING btree (tenant_id, scope, division_key, user_id);


--
-- Name: tenant_key_active_storage_attachments; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_active_storage_attachments ON public.active_storage_attachments USING btree (tenant_id, id);


--
-- Name: tenant_key_active_storage_blobs; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_active_storage_blobs ON public.active_storage_blobs USING btree (tenant_id, id);


--
-- Name: tenant_key_active_storage_variant_records; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_active_storage_variant_records ON public.active_storage_variant_records USING btree (tenant_id, id);


--
-- Name: tenant_key_activities; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_activities ON public.activities USING btree (tenant_id, id);


--
-- Name: tenant_key_activity_resources; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_activity_resources ON public.activity_resources USING btree (tenant_id, id);


--
-- Name: tenant_key_agent_tokens; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_agent_tokens ON public.agent_tokens USING btree (tenant_id, id);


--
-- Name: tenant_key_assemblies; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_assemblies ON public.assemblies USING btree (tenant_id, id);


--
-- Name: tenant_key_audit_events; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_audit_events ON public.audit_events USING btree (tenant_id, id);


--
-- Name: tenant_key_bid_items; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_bid_items ON public.bid_items USING btree (tenant_id, id);


--
-- Name: tenant_key_bid_revisions; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_bid_revisions ON public.bid_revisions USING btree (tenant_id, id);


--
-- Name: tenant_key_bid_summaries; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_bid_summaries ON public.bid_summaries USING btree (tenant_id, id);


--
-- Name: tenant_key_bids; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_bids ON public.bids USING btree (tenant_id, id);


--
-- Name: tenant_key_burden_tables; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_burden_tables ON public.burden_tables USING btree (tenant_id, id);


--
-- Name: tenant_key_cost_codes; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_cost_codes ON public.cost_codes USING btree (tenant_id, id);


--
-- Name: tenant_key_crew_members; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_crew_members ON public.crew_members USING btree (tenant_id, id);


--
-- Name: tenant_key_crews; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_crews ON public.crews USING btree (tenant_id, id);


--
-- Name: tenant_key_estimate_assist_runs; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_estimate_assist_runs ON public.estimate_assist_runs USING btree (tenant_id, id);


--
-- Name: tenant_key_formula_rules; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_formula_rules ON public.formula_rules USING btree (tenant_id, id);


--
-- Name: tenant_key_kit_change_proposals; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_kit_change_proposals ON public.kit_change_proposals USING btree (tenant_id, id);


--
-- Name: tenant_key_kit_revisions; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_kit_revisions ON public.kit_revisions USING btree (tenant_id, id);


--
-- Name: tenant_key_kit_upgrade_offers; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_kit_upgrade_offers ON public.kit_upgrade_offers USING btree (tenant_id, id);


--
-- Name: tenant_key_proposal_artifacts; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_proposal_artifacts ON public.proposal_artifacts USING btree (tenant_id, id);


--
-- Name: tenant_key_proposal_templates; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_proposal_templates ON public.proposal_templates USING btree (tenant_id, id);


--
-- Name: tenant_key_quote_packages; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_quote_packages ON public.quote_packages USING btree (tenant_id, id);


--
-- Name: tenant_key_quotes; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_quotes ON public.quotes USING btree (tenant_id, id);


--
-- Name: tenant_key_resources; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_resources ON public.resources USING btree (tenant_id, id);


--
-- Name: tenant_key_sessions; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_sessions ON public.sessions USING btree (tenant_id, id);


--
-- Name: tenant_key_shift_calendars; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_shift_calendars ON public.shift_calendars USING btree (tenant_id, id);


--
-- Name: tenant_key_spread_allocations; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_spread_allocations ON public.spread_allocations USING btree (tenant_id, id);


--
-- Name: tenant_key_users; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_users ON public.users USING btree (tenant_id, id);


--
-- Name: tenant_key_workspace_profiles; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tenant_key_workspace_profiles ON public.workspace_profiles USING btree (tenant_id, id);


--
-- Name: workspace_profiles fk_rails_026a5aff0d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.workspace_profiles
    ADD CONSTRAINT fk_rails_026a5aff0d FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: activity_resources fk_rails_054f7b1594; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activity_resources
    ADD CONSTRAINT fk_rails_054f7b1594 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: proposal_artifacts fk_rails_06ac36e652; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proposal_artifacts
    ADD CONSTRAINT fk_rails_06ac36e652 FOREIGN KEY (bid_revision_id) REFERENCES public.bid_revisions(id);


--
-- Name: users fk_rails_135c8f54b2; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT fk_rails_135c8f54b2 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: bid_summaries fk_rails_14aceccba2; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bid_summaries
    ADD CONSTRAINT fk_rails_14aceccba2 FOREIGN KEY (bid_revision_id) REFERENCES public.bid_revisions(id);


--
-- Name: crews fk_rails_1c3368ce11; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crews
    ADD CONSTRAINT fk_rails_1c3368ce11 FOREIGN KEY (kit_revision_id) REFERENCES public.kit_revisions(id);


--
-- Name: crew_members fk_rails_1df5f38cf7; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crew_members
    ADD CONSTRAINT fk_rails_1df5f38cf7 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: estimate_assist_runs fk_rails_220925ebba; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.estimate_assist_runs
    ADD CONSTRAINT fk_rails_220925ebba FOREIGN KEY (requested_by_id) REFERENCES public.users(id);


--
-- Name: proposal_templates fk_rails_22a14074c5; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proposal_templates
    ADD CONSTRAINT fk_rails_22a14074c5 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: spread_allocations fk_rails_2374b70a84; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.spread_allocations
    ADD CONSTRAINT fk_rails_2374b70a84 FOREIGN KEY (bid_revision_id) REFERENCES public.bid_revisions(id);


--
-- Name: cost_codes fk_rails_2b98d962e6; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cost_codes
    ADD CONSTRAINT fk_rails_2b98d962e6 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: assemblies fk_rails_31d839b082; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.assemblies
    ADD CONSTRAINT fk_rails_31d839b082 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: activity_resources fk_rails_31f34cacc1; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activity_resources
    ADD CONSTRAINT fk_rails_31f34cacc1 FOREIGN KEY (activity_id) REFERENCES public.activities(id);


--
-- Name: shift_calendars fk_rails_31faa80ea1; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.shift_calendars
    ADD CONSTRAINT fk_rails_31faa80ea1 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: kit_upgrade_offers fk_rails_398d084f01; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_upgrade_offers
    ADD CONSTRAINT fk_rails_398d084f01 FOREIGN KEY (bid_revision_id) REFERENCES public.bid_revisions(id);


--
-- Name: kit_upgrade_offers fk_rails_3bc1b66283; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_upgrade_offers
    ADD CONSTRAINT fk_rails_3bc1b66283 FOREIGN KEY (to_kit_revision_id) REFERENCES public.kit_revisions(id);


--
-- Name: activity_resources fk_rails_41389388f2; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activity_resources
    ADD CONSTRAINT fk_rails_41389388f2 FOREIGN KEY (resource_id) REFERENCES public.resources(id);


--
-- Name: active_storage_attachments fk_rails_416c0e3daf; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_attachments
    ADD CONSTRAINT fk_rails_416c0e3daf FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: kit_upgrade_offers fk_rails_4286087409; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_upgrade_offers
    ADD CONSTRAINT fk_rails_4286087409 FOREIGN KEY (offered_by_id) REFERENCES public.users(id);


--
-- Name: active_storage_variant_records fk_rails_44b5c7c4a1; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_variant_records
    ADD CONSTRAINT fk_rails_44b5c7c4a1 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: bid_revisions fk_rails_47e79c7dc6; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bid_revisions
    ADD CONSTRAINT fk_rails_47e79c7dc6 FOREIGN KEY (kit_revision_id) REFERENCES public.kit_revisions(id);


--
-- Name: agent_tokens fk_rails_48ed027925; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agent_tokens
    ADD CONSTRAINT fk_rails_48ed027925 FOREIGN KEY (created_by_user_id) REFERENCES public.users(id);


--
-- Name: shift_calendars fk_rails_4bd2320685; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.shift_calendars
    ADD CONSTRAINT fk_rails_4bd2320685 FOREIGN KEY (kit_revision_id) REFERENCES public.kit_revisions(id);


--
-- Name: sessions fk_rails_4cc5d929b0; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT fk_rails_4cc5d929b0 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: proposal_artifacts fk_rails_522895a80d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proposal_artifacts
    ADD CONSTRAINT fk_rails_522895a80d FOREIGN KEY (proposal_template_id) REFERENCES public.proposal_templates(id);


--
-- Name: quote_packages fk_rails_5235e1736d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quote_packages
    ADD CONSTRAINT fk_rails_5235e1736d FOREIGN KEY (bid_revision_id) REFERENCES public.bid_revisions(id);


--
-- Name: kit_revisions fk_rails_538fe255ca; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_revisions
    ADD CONSTRAINT fk_rails_538fe255ca FOREIGN KEY (published_by_id) REFERENCES public.users(id);


--
-- Name: bid_items fk_rails_5641c44799; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bid_items
    ADD CONSTRAINT fk_rails_5641c44799 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: bid_summaries fk_rails_571b4c4c81; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bid_summaries
    ADD CONSTRAINT fk_rails_571b4c4c81 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: quotes fk_rails_5eface6334; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quotes
    ADD CONSTRAINT fk_rails_5eface6334 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: resources fk_rails_64cdd37699; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resources
    ADD CONSTRAINT fk_rails_64cdd37699 FOREIGN KEY (burden_table_id) REFERENCES public.burden_tables(id);


--
-- Name: bid_items fk_rails_68fa77e79b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bid_items
    ADD CONSTRAINT fk_rails_68fa77e79b FOREIGN KEY (bid_revision_id) REFERENCES public.bid_revisions(id);


--
-- Name: active_storage_blobs fk_rails_717534d285; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_blobs
    ADD CONSTRAINT fk_rails_717534d285 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: estimate_assist_runs fk_rails_750b28bbc4; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.estimate_assist_runs
    ADD CONSTRAINT fk_rails_750b28bbc4 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: sessions fk_rails_758836b4f0; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT fk_rails_758836b4f0 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: workspace_profiles fk_rails_7d8bf75f3d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.workspace_profiles
    ADD CONSTRAINT fk_rails_7d8bf75f3d FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: crew_members fk_rails_7dbddd2569; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crew_members
    ADD CONSTRAINT fk_rails_7dbddd2569 FOREIGN KEY (resource_id) REFERENCES public.resources(id);


--
-- Name: bid_revisions fk_rails_7eb3adf6b6; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bid_revisions
    ADD CONSTRAINT fk_rails_7eb3adf6b6 FOREIGN KEY (bid_id) REFERENCES public.bids(id);


--
-- Name: kit_upgrade_offers fk_rails_83826d523b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_upgrade_offers
    ADD CONSTRAINT fk_rails_83826d523b FOREIGN KEY (resolved_by_id) REFERENCES public.users(id);


--
-- Name: burden_tables fk_rails_83bb145d41; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.burden_tables
    ADD CONSTRAINT fk_rails_83bb145d41 FOREIGN KEY (kit_revision_id) REFERENCES public.kit_revisions(id);


--
-- Name: kit_change_proposals fk_rails_8b6286da50; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_change_proposals
    ADD CONSTRAINT fk_rails_8b6286da50 FOREIGN KEY (base_kit_revision_id) REFERENCES public.kit_revisions(id);


--
-- Name: kit_change_proposals fk_rails_94c95d819b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_change_proposals
    ADD CONSTRAINT fk_rails_94c95d819b FOREIGN KEY (resulting_kit_revision_id) REFERENCES public.kit_revisions(id);


--
-- Name: active_storage_variant_records fk_rails_993965df05; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_variant_records
    ADD CONSTRAINT fk_rails_993965df05 FOREIGN KEY (blob_id) REFERENCES public.active_storage_blobs(id);


--
-- Name: resources fk_rails_a45a4f10e0; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resources
    ADD CONSTRAINT fk_rails_a45a4f10e0 FOREIGN KEY (kit_revision_id) REFERENCES public.kit_revisions(id);


--
-- Name: assemblies fk_rails_a977218332; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.assemblies
    ADD CONSTRAINT fk_rails_a977218332 FOREIGN KEY (kit_revision_id) REFERENCES public.kit_revisions(id);


--
-- Name: agent_tokens fk_rails_abc8a42f1c; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agent_tokens
    ADD CONSTRAINT fk_rails_abc8a42f1c FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: activities fk_rails_abdcfb11c6; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activities
    ADD CONSTRAINT fk_rails_abdcfb11c6 FOREIGN KEY (bid_item_id) REFERENCES public.bid_items(id);


--
-- Name: kit_change_proposals fk_rails_b05b266d5e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_change_proposals
    ADD CONSTRAINT fk_rails_b05b266d5e FOREIGN KEY (author_user_id) REFERENCES public.users(id);


--
-- Name: formula_rules fk_rails_b9977316a5; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.formula_rules
    ADD CONSTRAINT fk_rails_b9977316a5 FOREIGN KEY (kit_revision_id) REFERENCES public.kit_revisions(id);


--
-- Name: formula_rules fk_rails_ba27a0953f; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.formula_rules
    ADD CONSTRAINT fk_rails_ba27a0953f FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: quotes fk_rails_be5256573a; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quotes
    ADD CONSTRAINT fk_rails_be5256573a FOREIGN KEY (quote_package_id) REFERENCES public.quote_packages(id);


--
-- Name: proposal_artifacts fk_rails_c0dc6555e3; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proposal_artifacts
    ADD CONSTRAINT fk_rails_c0dc6555e3 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: crew_members fk_rails_c3a9b2bb4e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crew_members
    ADD CONSTRAINT fk_rails_c3a9b2bb4e FOREIGN KEY (crew_id) REFERENCES public.crews(id);


--
-- Name: active_storage_attachments fk_rails_c3b3935057; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_attachments
    ADD CONSTRAINT fk_rails_c3b3935057 FOREIGN KEY (blob_id) REFERENCES public.active_storage_blobs(id);


--
-- Name: spread_allocations fk_rails_c9ba7003a1; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.spread_allocations
    ADD CONSTRAINT fk_rails_c9ba7003a1 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: kit_upgrade_offers fk_rails_cbe97d124a; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_upgrade_offers
    ADD CONSTRAINT fk_rails_cbe97d124a FOREIGN KEY (from_kit_revision_id) REFERENCES public.kit_revisions(id);


--
-- Name: kit_revisions fk_rails_cd52d68db3; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_revisions
    ADD CONSTRAINT fk_rails_cd52d68db3 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: kit_change_proposals fk_rails_d053eaf9f0; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_change_proposals
    ADD CONSTRAINT fk_rails_d053eaf9f0 FOREIGN KEY (reviewed_by_id) REFERENCES public.users(id);


--
-- Name: kit_change_proposals fk_rails_d10fede529; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_change_proposals
    ADD CONSTRAINT fk_rails_d10fede529 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: audit_events fk_rails_d27dff91d1; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_events
    ADD CONSTRAINT fk_rails_d27dff91d1 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: estimate_assist_runs fk_rails_da1176a982; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.estimate_assist_runs
    ADD CONSTRAINT fk_rails_da1176a982 FOREIGN KEY (bid_revision_id) REFERENCES public.bid_revisions(id);


--
-- Name: cost_codes fk_rails_dbe70c4f75; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cost_codes
    ADD CONSTRAINT fk_rails_dbe70c4f75 FOREIGN KEY (kit_revision_id) REFERENCES public.kit_revisions(id);


--
-- Name: crews fk_rails_dc085c1acf; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crews
    ADD CONSTRAINT fk_rails_dc085c1acf FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: resources fk_rails_dc32a866bd; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resources
    ADD CONSTRAINT fk_rails_dc32a866bd FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: proposal_templates fk_rails_e129e17816; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proposal_templates
    ADD CONSTRAINT fk_rails_e129e17816 FOREIGN KEY (kit_revision_id) REFERENCES public.kit_revisions(id);


--
-- Name: kit_upgrade_offers fk_rails_e560b137b2; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_upgrade_offers
    ADD CONSTRAINT fk_rails_e560b137b2 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: bids fk_rails_e7dcf369d6; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bids
    ADD CONSTRAINT fk_rails_e7dcf369d6 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: quotes fk_rails_eb4a5a48ed; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quotes
    ADD CONSTRAINT fk_rails_eb4a5a48ed FOREIGN KEY (bid_revision_id) REFERENCES public.bid_revisions(id);


--
-- Name: spread_allocations fk_rails_edcf52cc47; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.spread_allocations
    ADD CONSTRAINT fk_rails_edcf52cc47 FOREIGN KEY (source_bid_item_id) REFERENCES public.bid_items(id);


--
-- Name: bid_revisions fk_rails_f2316969ec; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bid_revisions
    ADD CONSTRAINT fk_rails_f2316969ec FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: burden_tables fk_rails_f45849c2fe; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.burden_tables
    ADD CONSTRAINT fk_rails_f45849c2fe FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: quote_packages fk_rails_f9a243afac; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quote_packages
    ADD CONSTRAINT fk_rails_f9a243afac FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: audit_events fk_rails_fcd253d0d8; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_events
    ADD CONSTRAINT fk_rails_fcd253d0d8 FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: activities fk_rails_fd961d739b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activities
    ADD CONSTRAINT fk_rails_fd961d739b FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: crews fk_rails_fe65c0cd83; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crews
    ADD CONSTRAINT fk_rails_fe65c0cd83 FOREIGN KEY (default_shift_calendar_id) REFERENCES public.shift_calendars(id);


--
-- Name: active_storage_attachments same_tenant_active_storage_attachments_artifact_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_attachments
    ADD CONSTRAINT same_tenant_active_storage_attachments_artifact_id FOREIGN KEY (tenant_id, artifact_id) REFERENCES public.proposal_artifacts(tenant_id, id);


--
-- Name: active_storage_attachments same_tenant_active_storage_attachments_blob_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_attachments
    ADD CONSTRAINT same_tenant_active_storage_attachments_blob_id FOREIGN KEY (tenant_id, blob_id) REFERENCES public.active_storage_blobs(tenant_id, id);


--
-- Name: active_storage_attachments same_tenant_active_storage_attachments_quote_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_attachments
    ADD CONSTRAINT same_tenant_active_storage_attachments_quote_id FOREIGN KEY (tenant_id, quote_id) REFERENCES public.quotes(tenant_id, id);


--
-- Name: active_storage_variant_records same_tenant_active_storage_variant_records_blob_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_variant_records
    ADD CONSTRAINT same_tenant_active_storage_variant_records_blob_id FOREIGN KEY (tenant_id, blob_id) REFERENCES public.active_storage_blobs(tenant_id, id);


--
-- Name: activities same_tenant_activities_assembled_from_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activities
    ADD CONSTRAINT same_tenant_activities_assembled_from_id FOREIGN KEY (tenant_id, assembled_from_id) REFERENCES public.assemblies(tenant_id, id);


--
-- Name: activities same_tenant_activities_bid_item_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activities
    ADD CONSTRAINT same_tenant_activities_bid_item_id FOREIGN KEY (tenant_id, bid_item_id) REFERENCES public.bid_items(tenant_id, id);


--
-- Name: activity_resources same_tenant_activity_resources_activity_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activity_resources
    ADD CONSTRAINT same_tenant_activity_resources_activity_id FOREIGN KEY (tenant_id, activity_id) REFERENCES public.activities(tenant_id, id);


--
-- Name: activity_resources same_tenant_activity_resources_resource_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activity_resources
    ADD CONSTRAINT same_tenant_activity_resources_resource_id FOREIGN KEY (tenant_id, resource_id) REFERENCES public.resources(tenant_id, id);


--
-- Name: agent_tokens same_tenant_agent_tokens_created_by_user_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.agent_tokens
    ADD CONSTRAINT same_tenant_agent_tokens_created_by_user_id FOREIGN KEY (tenant_id, created_by_user_id) REFERENCES public.users(tenant_id, id);


--
-- Name: assemblies same_tenant_assemblies_kit_revision_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.assemblies
    ADD CONSTRAINT same_tenant_assemblies_kit_revision_id FOREIGN KEY (tenant_id, kit_revision_id) REFERENCES public.kit_revisions(tenant_id, id);


--
-- Name: audit_events same_tenant_audit_events_agent_token_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_events
    ADD CONSTRAINT same_tenant_audit_events_agent_token_id FOREIGN KEY (tenant_id, agent_token_id) REFERENCES public.agent_tokens(tenant_id, id);


--
-- Name: audit_events same_tenant_audit_events_user_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_events
    ADD CONSTRAINT same_tenant_audit_events_user_id FOREIGN KEY (tenant_id, user_id) REFERENCES public.users(tenant_id, id);


--
-- Name: bid_items same_tenant_bid_items_bid_revision_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bid_items
    ADD CONSTRAINT same_tenant_bid_items_bid_revision_id FOREIGN KEY (tenant_id, bid_revision_id) REFERENCES public.bid_revisions(tenant_id, id);


--
-- Name: bid_revisions same_tenant_bid_revisions_bid_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bid_revisions
    ADD CONSTRAINT same_tenant_bid_revisions_bid_id FOREIGN KEY (tenant_id, bid_id) REFERENCES public.bids(tenant_id, id);


--
-- Name: bid_revisions same_tenant_bid_revisions_kit_revision_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bid_revisions
    ADD CONSTRAINT same_tenant_bid_revisions_kit_revision_id FOREIGN KEY (tenant_id, kit_revision_id) REFERENCES public.kit_revisions(tenant_id, id);


--
-- Name: bid_summaries same_tenant_bid_summaries_bid_revision_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bid_summaries
    ADD CONSTRAINT same_tenant_bid_summaries_bid_revision_id FOREIGN KEY (tenant_id, bid_revision_id) REFERENCES public.bid_revisions(tenant_id, id);


--
-- Name: burden_tables same_tenant_burden_tables_kit_revision_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.burden_tables
    ADD CONSTRAINT same_tenant_burden_tables_kit_revision_id FOREIGN KEY (tenant_id, kit_revision_id) REFERENCES public.kit_revisions(tenant_id, id);


--
-- Name: cost_codes same_tenant_cost_codes_kit_revision_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cost_codes
    ADD CONSTRAINT same_tenant_cost_codes_kit_revision_id FOREIGN KEY (tenant_id, kit_revision_id) REFERENCES public.kit_revisions(tenant_id, id);


--
-- Name: crew_members same_tenant_crew_members_crew_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crew_members
    ADD CONSTRAINT same_tenant_crew_members_crew_id FOREIGN KEY (tenant_id, crew_id) REFERENCES public.crews(tenant_id, id);


--
-- Name: crew_members same_tenant_crew_members_resource_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crew_members
    ADD CONSTRAINT same_tenant_crew_members_resource_id FOREIGN KEY (tenant_id, resource_id) REFERENCES public.resources(tenant_id, id);


--
-- Name: crews same_tenant_crews_default_shift_calendar_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crews
    ADD CONSTRAINT same_tenant_crews_default_shift_calendar_id FOREIGN KEY (tenant_id, default_shift_calendar_id) REFERENCES public.shift_calendars(tenant_id, id);


--
-- Name: crews same_tenant_crews_kit_revision_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.crews
    ADD CONSTRAINT same_tenant_crews_kit_revision_id FOREIGN KEY (tenant_id, kit_revision_id) REFERENCES public.kit_revisions(tenant_id, id);


--
-- Name: estimate_assist_runs same_tenant_estimate_assist_runs_bid_revision_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.estimate_assist_runs
    ADD CONSTRAINT same_tenant_estimate_assist_runs_bid_revision_id FOREIGN KEY (tenant_id, bid_revision_id) REFERENCES public.bid_revisions(tenant_id, id);


--
-- Name: estimate_assist_runs same_tenant_estimate_assist_runs_requested_by_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.estimate_assist_runs
    ADD CONSTRAINT same_tenant_estimate_assist_runs_requested_by_id FOREIGN KEY (tenant_id, requested_by_id) REFERENCES public.users(tenant_id, id);


--
-- Name: formula_rules same_tenant_formula_rules_kit_revision_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.formula_rules
    ADD CONSTRAINT same_tenant_formula_rules_kit_revision_id FOREIGN KEY (tenant_id, kit_revision_id) REFERENCES public.kit_revisions(tenant_id, id);


--
-- Name: kit_change_proposals same_tenant_kit_change_proposals_author_user_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_change_proposals
    ADD CONSTRAINT same_tenant_kit_change_proposals_author_user_id FOREIGN KEY (tenant_id, author_user_id) REFERENCES public.users(tenant_id, id);


--
-- Name: kit_change_proposals same_tenant_kit_change_proposals_base_kit_revision_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_change_proposals
    ADD CONSTRAINT same_tenant_kit_change_proposals_base_kit_revision_id FOREIGN KEY (tenant_id, base_kit_revision_id) REFERENCES public.kit_revisions(tenant_id, id);


--
-- Name: kit_change_proposals same_tenant_kit_change_proposals_resulting_kit_revision_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_change_proposals
    ADD CONSTRAINT same_tenant_kit_change_proposals_resulting_kit_revision_id FOREIGN KEY (tenant_id, resulting_kit_revision_id) REFERENCES public.kit_revisions(tenant_id, id);


--
-- Name: kit_change_proposals same_tenant_kit_change_proposals_reviewed_by_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_change_proposals
    ADD CONSTRAINT same_tenant_kit_change_proposals_reviewed_by_id FOREIGN KEY (tenant_id, reviewed_by_id) REFERENCES public.users(tenant_id, id);


--
-- Name: kit_revisions same_tenant_kit_revisions_published_by_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_revisions
    ADD CONSTRAINT same_tenant_kit_revisions_published_by_id FOREIGN KEY (tenant_id, published_by_id) REFERENCES public.users(tenant_id, id);


--
-- Name: kit_upgrade_offers same_tenant_kit_upgrade_offers_bid_revision_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_upgrade_offers
    ADD CONSTRAINT same_tenant_kit_upgrade_offers_bid_revision_id FOREIGN KEY (tenant_id, bid_revision_id) REFERENCES public.bid_revisions(tenant_id, id);


--
-- Name: kit_upgrade_offers same_tenant_kit_upgrade_offers_from_kit_revision_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_upgrade_offers
    ADD CONSTRAINT same_tenant_kit_upgrade_offers_from_kit_revision_id FOREIGN KEY (tenant_id, from_kit_revision_id) REFERENCES public.kit_revisions(tenant_id, id);


--
-- Name: kit_upgrade_offers same_tenant_kit_upgrade_offers_offered_by_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_upgrade_offers
    ADD CONSTRAINT same_tenant_kit_upgrade_offers_offered_by_id FOREIGN KEY (tenant_id, offered_by_id) REFERENCES public.users(tenant_id, id);


--
-- Name: kit_upgrade_offers same_tenant_kit_upgrade_offers_resolved_by_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_upgrade_offers
    ADD CONSTRAINT same_tenant_kit_upgrade_offers_resolved_by_id FOREIGN KEY (tenant_id, resolved_by_id) REFERENCES public.users(tenant_id, id);


--
-- Name: kit_upgrade_offers same_tenant_kit_upgrade_offers_to_kit_revision_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.kit_upgrade_offers
    ADD CONSTRAINT same_tenant_kit_upgrade_offers_to_kit_revision_id FOREIGN KEY (tenant_id, to_kit_revision_id) REFERENCES public.kit_revisions(tenant_id, id);


--
-- Name: proposal_artifacts same_tenant_proposal_artifacts_bid_revision_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proposal_artifacts
    ADD CONSTRAINT same_tenant_proposal_artifacts_bid_revision_id FOREIGN KEY (tenant_id, bid_revision_id) REFERENCES public.bid_revisions(tenant_id, id);


--
-- Name: proposal_artifacts same_tenant_proposal_artifacts_proposal_template_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proposal_artifacts
    ADD CONSTRAINT same_tenant_proposal_artifacts_proposal_template_id FOREIGN KEY (tenant_id, proposal_template_id) REFERENCES public.proposal_templates(tenant_id, id);


--
-- Name: proposal_templates same_tenant_proposal_templates_kit_revision_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.proposal_templates
    ADD CONSTRAINT same_tenant_proposal_templates_kit_revision_id FOREIGN KEY (tenant_id, kit_revision_id) REFERENCES public.kit_revisions(tenant_id, id);


--
-- Name: quote_packages same_tenant_quote_packages_bid_revision_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quote_packages
    ADD CONSTRAINT same_tenant_quote_packages_bid_revision_id FOREIGN KEY (tenant_id, bid_revision_id) REFERENCES public.bid_revisions(tenant_id, id);


--
-- Name: quotes same_tenant_quotes_bid_revision_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quotes
    ADD CONSTRAINT same_tenant_quotes_bid_revision_id FOREIGN KEY (tenant_id, bid_revision_id) REFERENCES public.bid_revisions(tenant_id, id);


--
-- Name: quotes same_tenant_quotes_quote_package_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quotes
    ADD CONSTRAINT same_tenant_quotes_quote_package_id FOREIGN KEY (tenant_id, quote_package_id) REFERENCES public.quote_packages(tenant_id, id);


--
-- Name: resources same_tenant_resources_burden_table_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resources
    ADD CONSTRAINT same_tenant_resources_burden_table_id FOREIGN KEY (tenant_id, burden_table_id) REFERENCES public.burden_tables(tenant_id, id);


--
-- Name: resources same_tenant_resources_kit_revision_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resources
    ADD CONSTRAINT same_tenant_resources_kit_revision_id FOREIGN KEY (tenant_id, kit_revision_id) REFERENCES public.kit_revisions(tenant_id, id);


--
-- Name: sessions same_tenant_sessions_user_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT same_tenant_sessions_user_id FOREIGN KEY (tenant_id, user_id) REFERENCES public.users(tenant_id, id);


--
-- Name: shift_calendars same_tenant_shift_calendars_kit_revision_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.shift_calendars
    ADD CONSTRAINT same_tenant_shift_calendars_kit_revision_id FOREIGN KEY (tenant_id, kit_revision_id) REFERENCES public.kit_revisions(tenant_id, id);


--
-- Name: spread_allocations same_tenant_spread_allocations_bid_revision_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.spread_allocations
    ADD CONSTRAINT same_tenant_spread_allocations_bid_revision_id FOREIGN KEY (tenant_id, bid_revision_id) REFERENCES public.bid_revisions(tenant_id, id);


--
-- Name: spread_allocations same_tenant_spread_allocations_source_bid_item_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.spread_allocations
    ADD CONSTRAINT same_tenant_spread_allocations_source_bid_item_id FOREIGN KEY (tenant_id, source_bid_item_id) REFERENCES public.bid_items(tenant_id, id);


--
-- Name: workspace_profiles same_tenant_workspace_profiles_user_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.workspace_profiles
    ADD CONSTRAINT same_tenant_workspace_profiles_user_id FOREIGN KEY (tenant_id, user_id) REFERENCES public.users(tenant_id, id);


--
-- Name: active_storage_attachments; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.active_storage_attachments ENABLE ROW LEVEL SECURITY;

--
-- Name: active_storage_blobs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.active_storage_blobs ENABLE ROW LEVEL SECURITY;

--
-- Name: active_storage_variant_records; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.active_storage_variant_records ENABLE ROW LEVEL SECURITY;

--
-- Name: activities; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.activities ENABLE ROW LEVEL SECURITY;

--
-- Name: activity_resources; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.activity_resources ENABLE ROW LEVEL SECURITY;

--
-- Name: agent_tokens; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.agent_tokens ENABLE ROW LEVEL SECURITY;

--
-- Name: assemblies; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.assemblies ENABLE ROW LEVEL SECURITY;

--
-- Name: audit_events; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.audit_events ENABLE ROW LEVEL SECURITY;

--
-- Name: bid_items; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.bid_items ENABLE ROW LEVEL SECURITY;

--
-- Name: bid_revisions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.bid_revisions ENABLE ROW LEVEL SECURITY;

--
-- Name: bid_summaries; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.bid_summaries ENABLE ROW LEVEL SECURITY;

--
-- Name: bids; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.bids ENABLE ROW LEVEL SECURITY;

--
-- Name: burden_tables; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.burden_tables ENABLE ROW LEVEL SECURITY;

--
-- Name: cost_codes; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.cost_codes ENABLE ROW LEVEL SECURITY;

--
-- Name: crew_members; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.crew_members ENABLE ROW LEVEL SECURITY;

--
-- Name: crews; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.crews ENABLE ROW LEVEL SECURITY;

--
-- Name: estimate_assist_runs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.estimate_assist_runs ENABLE ROW LEVEL SECURITY;

--
-- Name: formula_rules; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.formula_rules ENABLE ROW LEVEL SECURITY;

--
-- Name: agent_tokens identity_lookup; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY identity_lookup ON public.agent_tokens FOR SELECT USING (((CURRENT_USER = pg_get_userbyid(( SELECT pg_class.relowner
   FROM pg_class
  WHERE (pg_class.oid = ('public.agent_tokens'::regclass)::oid)))) AND ((token_digest)::text = current_setting('app.lookup_key'::text, true))));


--
-- Name: sessions identity_lookup; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY identity_lookup ON public.sessions FOR SELECT USING (((CURRENT_USER = pg_get_userbyid(( SELECT pg_class.relowner
   FROM pg_class
  WHERE (pg_class.oid = ('public.sessions'::regclass)::oid)))) AND ((id)::text = current_setting('app.lookup_key'::text, true))));


--
-- Name: tenants identity_lookup; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY identity_lookup ON public.tenants FOR SELECT USING (((CURRENT_USER = pg_get_userbyid(( SELECT pg_class.relowner
   FROM pg_class
  WHERE (pg_class.oid = ('public.tenants'::regclass)::oid)))) AND ((slug)::text = current_setting('app.lookup_key'::text, true))));


--
-- Name: kit_change_proposals; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.kit_change_proposals ENABLE ROW LEVEL SECURITY;

--
-- Name: kit_revisions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.kit_revisions ENABLE ROW LEVEL SECURITY;

--
-- Name: kit_upgrade_offers; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.kit_upgrade_offers ENABLE ROW LEVEL SECURITY;

--
-- Name: proposal_artifacts; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.proposal_artifacts ENABLE ROW LEVEL SECURITY;

--
-- Name: proposal_templates; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.proposal_templates ENABLE ROW LEVEL SECURITY;

--
-- Name: quote_packages; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.quote_packages ENABLE ROW LEVEL SECURITY;

--
-- Name: quotes; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.quotes ENABLE ROW LEVEL SECURITY;

--
-- Name: resources; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.resources ENABLE ROW LEVEL SECURITY;

--
-- Name: sessions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.sessions ENABLE ROW LEVEL SECURITY;

--
-- Name: shift_calendars; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.shift_calendars ENABLE ROW LEVEL SECURITY;

--
-- Name: spread_allocations; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.spread_allocations ENABLE ROW LEVEL SECURITY;

--
-- Name: active_storage_attachments tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.active_storage_attachments USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: active_storage_blobs tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.active_storage_blobs USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: active_storage_variant_records tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.active_storage_variant_records USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: activities tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.activities USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: activity_resources tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.activity_resources USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: agent_tokens tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.agent_tokens USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: assemblies tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.assemblies USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: audit_events tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.audit_events USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: bid_items tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.bid_items USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: bid_revisions tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.bid_revisions USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: bid_summaries tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.bid_summaries USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: bids tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.bids USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: burden_tables tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.burden_tables USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: cost_codes tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.cost_codes USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: crew_members tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.crew_members USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: crews tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.crews USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: estimate_assist_runs tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.estimate_assist_runs USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: formula_rules tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.formula_rules USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: kit_change_proposals tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.kit_change_proposals USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: kit_revisions tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.kit_revisions USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: kit_upgrade_offers tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.kit_upgrade_offers USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: proposal_artifacts tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.proposal_artifacts USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: proposal_templates tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.proposal_templates USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: quote_packages tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.quote_packages USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: quotes tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.quotes USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: resources tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.resources USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: sessions tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.sessions USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: shift_calendars tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.shift_calendars USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: spread_allocations tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.spread_allocations USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: tenants tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.tenants USING ((id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: users tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.users USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: workspace_profiles tenant_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation ON public.workspace_profiles USING ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant))) WITH CHECK ((tenant_id = ( SELECT public.le_current_tenant() AS le_current_tenant)));


--
-- Name: tenants; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.tenants ENABLE ROW LEVEL SECURITY;

--
-- Name: users; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;

--
-- Name: workspace_profiles; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.workspace_profiles ENABLE ROW LEVEL SECURITY;

--
-- PostgreSQL database dump complete
--

SET search_path TO "$user", public;

INSERT INTO "schema_migrations" (version) VALUES
('20261218010000'),
('20261217230000'),
('20261216025610'),
('20261216010000'),
('20261216000400'),
('20261215233000'),
('20261215231100'),
('20261215231000'),
('20261215123800'),
('20261215123738'),
('20261215021000'),
('20261215020000'),
('20261215015925'),
('20261215015924'),
('20261215015920');
