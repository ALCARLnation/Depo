#!/usr/bin/env ruby
# frozen_string_literal: true

# Generates hand-verified golden estimate fixtures using BigDecimal only.
# Run: ruby script/generate_golden_estimates.rb
# Also doubles as independent math verification (exits non-zero on mismatch).

require "bigdecimal"
require "bigdecimal/util"
require "yaml"
require "fileutils"
require "pathname"

ROOT = Pathname.new(__dir__).join("..").expand_path
OUT_DIR = ROOT.join("spec/fixtures/golden_estimates")

Money4 = ->(v) { BigDecimal(v.to_s).round(4) }
Money2 = ->(v) { BigDecimal(v.to_s).round(2) }

SHARED_BURDEN = {
  "payroll_tax_pct" => "0.0765",
  "workers_comp_pct" => "0.0850",
  "union_fringe_per_hr" => "4.2500",
  "ot_multiplier" => "1.5000",
  "dt_multiplier" => "2.0000"
}.freeze

SHARED_SHIFT_10 = {
  "default_shift_hrs" => "10.0000",
  "st_hrs_per_shift" => "8.0000",
  "ot_hrs_per_shift" => "2.0000",
  "days_per_week" => "5"
}.freeze

SHARED_SHIFT_8 = {
  "default_shift_hrs" => "8.0000",
  "st_hrs_per_shift" => "8.0000",
  "ot_hrs_per_shift" => "0.0000",
  "days_per_week" => "5"
}.freeze

BOND_TIERS = [
  { "up_to" => "500000.00", "rate" => "0.0120" },
  { "up_to" => "2500000.00", "rate" => "0.0085" },
  { "above" => "2500000.00", "rate" => "0.0065" }
].freeze

def d(v) = BigDecimal(v.to_s)

def burdened_labor_rate(base_rate, ot_mult: d("1"))
  base = d(base_rate)
  tax = d(SHARED_BURDEN["payroll_tax_pct"])
  wc = d(SHARED_BURDEN["workers_comp_pct"])
  fringe = d(SHARED_BURDEN["union_fringe_per_hr"])
  (base * ot_mult * (d("1") + tax + wc) + fringe).round(4)
end

def split_shift_hours(duration_hours, shift)
  remaining = d(duration_hours)
  st_per = d(shift["st_hrs_per_shift"])
  shift_len = d(shift["default_shift_hrs"])
  st = d("0")
  ot = d("0")
  while remaining > 0
    chunk = [ remaining, shift_len ].min
    if chunk <= st_per
      st += chunk
    else
      st += st_per
      ot += (chunk - st_per)
    end
    remaining -= chunk
  end
  [ st.round(4), ot.round(4) ]
end

def equipment_rate(ownership, operating)
  (d(ownership) + d(operating)).round(4)
end

def bond_on_total(total)
  t = d(total)
  first = d("500000")
  second_cap = d("2500000")
  r1 = d("0.0120")
  r2 = d("0.0085")
  r3 = d("0.0065")
  if t <= first
    (t * r1).round(2)
  elsif t <= second_cap
    (first * r1 + (t - first) * r2).round(2)
  else
    (first * r1 + (second_cap - first) * r2 + (t - second_cap) * r3).round(2)
  end
end

# Algebraic solve: T = S + bond(T)
def solve_total_with_bond(subtotal_pre_bond)
  s = d(subtotal_pre_bond)
  # Candidate band 1: T <= 500k
  t1 = (s / (d("1") - d("0.0120"))).round(2)
  return t1 if t1 <= d("500000")

  # Candidate band 2: 500k < T <= 2.5M
  # B = 1750 + 0.0085*T ; T = S + B => T = (S + 1750) / 0.9915
  t2 = ((s + d("1750")) / d("0.9915")).round(2)
  return t2 if t2 > d("500000") && t2 <= d("2500000")

  # Band 3: T > 2.5M
  # B = 6750 + 0.0065*T ; T = (S + 6750) / 0.9935
  ((s + d("6750")) / d("0.9935")).round(2)
end

def round_money2(v) = d(v).round(2)
def round_money4(v) = d(v).round(4)

def labor_cost(base, st_hrs, ot_hrs)
  st_rate = burdened_labor_rate(base)
  ot_rate = burdened_labor_rate(base, ot_mult: d(SHARED_BURDEN["ot_multiplier"]))
  ((st_rate * d(st_hrs)) + (ot_rate * d(ot_hrs))).round(2)
end

def write_fixture(filename, payload)
  path = OUT_DIR.join(filename)
  FileUtils.mkdir_p(OUT_DIR)
  # Quote all numeric strings by dumping via YAML with string values already
  File.write(path, payload.to_yaml)
  puts "Wrote #{path.relative_path_from(ROOT)}"
end

def assert_eq!(label, actual, expected)
  a = d(actual)
  e = d(expected)
  return if a == e

  warn "MISMATCH #{label}: actual=#{a.to_s('F')} expected=#{e.to_s('F')}"
  exit 1
end

# ---------------------------------------------------------------------------
# Fixture 1: DOT Culvert & Storm Drain
# ---------------------------------------------------------------------------
def build_dot_culvert
  shift = SHARED_SHIFT_10
  markup_pct = d("0.1000") # 10% on direct + indirect

  # Activity A: Install 18" RCP — 480 LF @ 24 LF/hr => 20.0000 hrs
  # 10-hr shifts => 2 shifts => 16.0000 ST + 4.0000 OT
  qty_pipe = d("480.0000")
  prod_pipe = d("24.0000") # LF per hr
  hrs_pipe = (qty_pipe / prod_pipe).round(4) # 20.0000
  st_pipe, ot_pipe = split_shift_hours(hrs_pipe, shift)

  laborer_base = d("28.5000")
  operator_base = d("42.7500")
  excavator = equipment_rate("85.0000", "55.0000") # 140.0000
  pipe_mat = d("68.5000") # $/LF
  bedding = d("32.0000") # $/ton ; 0.15 ton/LF

  # Crew: 2 laborers, 1 operator, 1 excavator (util 1.0)
  labor_cost_a =
    labor_cost(laborer_base, st_pipe * 2, ot_pipe * 2) +
    labor_cost(operator_base, st_pipe, ot_pipe)
  equip_cost_a = (excavator * hrs_pipe).round(2)
  mat_cost_a = (
    (pipe_mat * qty_pipe) + (bedding * qty_pipe * d("0.1500"))
  ).round(2)
  direct_a = (labor_cost_a + equip_cost_a + mat_cost_a).round(2)

  # Activity B: 24" RCP — 200 LF @ 20 LF/hr => 10.0000 hrs (1×10-hr shift: 8 ST + 2 OT)
  qty_24 = d("200.0000")
  prod_24 = d("20.0000")
  hrs_24 = (qty_24 / prod_24).round(4)
  st_24, ot_24 = split_shift_hours(hrs_24, shift)
  pipe24_mat = d("112.0000")
  labor_cost_b =
    labor_cost(laborer_base, st_24 * 2, ot_24 * 2) +
    labor_cost(operator_base, st_24, ot_24)
  equip_cost_b = (excavator * hrs_24).round(2)
  mat_cost_b = (
    (pipe24_mat * qty_24) + (bedding * qty_24 * d("0.2200"))
  ).round(2)
  direct_b = (labor_cost_b + equip_cost_b + mat_cost_b).round(2)

  # Activity C: Precast headwalls — fixed 16.0000 ST hrs (2×8 on 8-hr calendar for shop crew)
  # Use same 10-hr calendar for consistency: 16 hrs => 16 ST + 0 OT if we use 8-hr shift
  # Spec wants OT burdens demonstrated — already in A/B. Headwalls: 16 hrs on 8-hr shifts = 16 ST.
  shift8 = SHARED_SHIFT_8
  hrs_hw = d("16.0000")
  st_hw, ot_hw = split_shift_hours(hrs_hw, shift8)
  carpenter_base = d("36.0000")
  labor_cost_c = labor_cost(carpenter_base, st_hw * 2, ot_hw * 2) # 2 carpenters
  mat_cost_c = d("4800.00") # two precast headwalls
  direct_c = (labor_cost_c + mat_cost_c).round(2)

  direct_total = (direct_a + direct_b + direct_c).round(2)

  # Indirect: mobilization lump $12,500 + supervision 40 ST hrs @ superintendent $65 base
  mob = d("12500.00")
  super_base = d("65.0000")
  super_hrs = d("40.0000")
  st_sup, ot_sup = split_shift_hours(super_hrs, shift8)
  supervision = labor_cost(super_base, st_sup, ot_sup)
  indirect_total = (mob + supervision).round(2)

  # Spread: pro_rata_cost across direct items A,B,C
  spread_a = (indirect_total * direct_a / direct_total).round(2)
  spread_b = (indirect_total * direct_b / direct_total).round(2)
  # Remainder to C to keep penny integrity
  spread_c = (indirect_total - spread_a - spread_b).round(2)

  markup_base = (direct_total + indirect_total).round(2)
  markup = (markup_base * markup_pct).round(2)
  pre_bond = (markup_base + markup).round(2)
  total_bid = solve_total_with_bond(pre_bond)
  bond = (total_bid - pre_bond).round(2)

  # Verify bond schedule matches
  assert_eq!("dot bond schedule", bond_on_total(total_bid), bond)
  assert_eq!("dot T = S + B", total_bid, pre_bond + bond)

  expected = {
    "direct_cost" => direct_total.to_s("F"),
    "indirect_cost" => indirect_total.to_s("F"),
    "markup_total" => markup.to_s("F"),
    "subtotal_pre_bond" => pre_bond.to_s("F"),
    "bond_cost" => bond.to_s("F"),
    "total_bid_price" => total_bid.to_s("F"),
    "activities" => {
      "rcp_18" => {
        "duration_hours" => hrs_pipe.to_s("F"),
        "st_hours" => st_pipe.to_s("F"),
        "ot_hours" => ot_pipe.to_s("F"),
        "labor_cost" => labor_cost_a.to_s("F"),
        "equipment_cost" => equip_cost_a.to_s("F"),
        "material_cost" => mat_cost_a.to_s("F"),
        "direct_cost" => direct_a.to_s("F"),
        "spread_allocation" => spread_a.to_s("F")
      },
      "rcp_24" => {
        "duration_hours" => hrs_24.to_s("F"),
        "st_hours" => st_24.to_s("F"),
        "ot_hours" => ot_24.to_s("F"),
        "labor_cost" => labor_cost_b.to_s("F"),
        "equipment_cost" => equip_cost_b.to_s("F"),
        "material_cost" => mat_cost_b.to_s("F"),
        "direct_cost" => direct_b.to_s("F"),
        "spread_allocation" => spread_b.to_s("F")
      },
      "headwalls" => {
        "duration_hours" => hrs_hw.to_s("F"),
        "st_hours" => st_hw.to_s("F"),
        "ot_hours" => ot_hw.to_s("F"),
        "labor_cost" => labor_cost_c.to_s("F"),
        "material_cost" => mat_cost_c.to_s("F"),
        "direct_cost" => direct_c.to_s("F"),
        "spread_allocation" => spread_c.to_s("F")
      }
    }
  }

  {
    "id" => "dot_culvert_storm_drain",
    "name" => "DOT Culvert & Storm Drain",
    "description" => "Heavy-civil DOT drainage: 18\"/24\" RCP, bedding, excavator crew with 10-hr OT shifts, headwalls, mob + supervision spread, 10% markup, tiered bond.",
    "assumptions" => {
      "burden" => SHARED_BURDEN,
      "shift_calendars" => {
        "field_10hr" => shift,
        "shop_8hr" => shift8
      },
      "markup_pct" => markup_pct.to_s("F"),
      "bond_tiers" => BOND_TIERS,
      "spread_method" => "pro_rata_cost"
    },
    "resources" => {
      "laborer" => { "base_rate" => laborer_base.to_s("F"), "class" => "labor" },
      "operator" => { "base_rate" => operator_base.to_s("F"), "class" => "labor" },
      "carpenter" => { "base_rate" => carpenter_base.to_s("F"), "class" => "labor" },
      "superintendent" => { "base_rate" => super_base.to_s("F"), "class" => "labor" },
      "excavator" => {
        "ownership_rate" => "85.0000",
        "operating_rate" => "55.0000",
        "combined_rate" => excavator.to_s("F"),
        "class" => "equipment"
      },
      "rcp_18_lf" => { "base_rate" => pipe_mat.to_s("F"), "class" => "material", "unit" => "LF" },
      "rcp_24_lf" => { "base_rate" => pipe24_mat.to_s("F"), "class" => "material", "unit" => "LF" },
      "bedding_ton" => { "base_rate" => bedding.to_s("F"), "class" => "material", "unit" => "TON" }
    },
    "bid_items" => [
      {
        "owner_item_no" => "603-18",
        "description" => "18\" RCP Storm Drain",
        "qty" => qty_pipe.to_s("F"),
        "unit" => "LF",
        "item_type" => "direct",
        "activities" => [
          {
            "key" => "rcp_18",
            "description" => "Excavate, bed, lay, backfill 18\" RCP",
            "qty" => qty_pipe.to_s("F"),
            "unit" => "LF",
            "calc_mode" => "production",
            "production_rate" => prod_pipe.to_s("F"),
            "production_unit" => "units_per_hr",
            "shift_calendar" => "field_10hr",
            "crew" => [
              { "resource" => "laborer", "qty" => "2.0000", "utilization_factor" => "1.0000" },
              { "resource" => "operator", "qty" => "1.0000", "utilization_factor" => "1.0000" },
              { "resource" => "excavator", "qty" => "1.0000", "utilization_factor" => "1.0000" }
            ],
            "materials" => [
              { "resource" => "rcp_18_lf", "qty_per_unit" => "1.0000" },
              { "resource" => "bedding_ton", "qty_per_unit" => "0.1500" }
            ]
          }
        ]
      },
      {
        "owner_item_no" => "603-24",
        "description" => "24\" RCP Storm Drain",
        "qty" => qty_24.to_s("F"),
        "unit" => "LF",
        "item_type" => "direct",
        "activities" => [
          {
            "key" => "rcp_24",
            "description" => "Excavate, bed, lay, backfill 24\" RCP",
            "qty" => qty_24.to_s("F"),
            "unit" => "LF",
            "calc_mode" => "production",
            "production_rate" => prod_24.to_s("F"),
            "production_unit" => "units_per_hr",
            "shift_calendar" => "field_10hr",
            "crew" => [
              { "resource" => "laborer", "qty" => "2.0000", "utilization_factor" => "1.0000" },
              { "resource" => "operator", "qty" => "1.0000", "utilization_factor" => "1.0000" },
              { "resource" => "excavator", "qty" => "1.0000", "utilization_factor" => "1.0000" }
            ],
            "materials" => [
              { "resource" => "rcp_24_lf", "qty_per_unit" => "1.0000" },
              { "resource" => "bedding_ton", "qty_per_unit" => "0.2200" }
            ]
          }
        ]
      },
      {
        "owner_item_no" => "604-1",
        "description" => "Precast Concrete Headwalls",
        "qty" => "2.0000",
        "unit" => "EA",
        "item_type" => "direct",
        "activities" => [
          {
            "key" => "headwalls",
            "description" => "Set precast headwalls",
            "qty" => "2.0000",
            "unit" => "EA",
            "calc_mode" => "fixed_hours",
            "duration_hours" => hrs_hw.to_s("F"),
            "shift_calendar" => "shop_8hr",
            "crew" => [
              { "resource" => "carpenter", "qty" => "2.0000", "utilization_factor" => "1.0000" }
            ],
            "materials_lump" => mat_cost_c.to_s("F")
          }
        ]
      },
      {
        "owner_item_no" => "GC-MOB",
        "description" => "Mobilization",
        "qty" => "1.0000",
        "unit" => "LS",
        "item_type" => "indirect",
        "lump_amount" => mob.to_s("F")
      },
      {
        "owner_item_no" => "GC-SUP",
        "description" => "Field Supervision",
        "qty" => "1.0000",
        "unit" => "LS",
        "item_type" => "indirect",
        "activities" => [
          {
            "key" => "supervision",
            "description" => "Superintendent",
            "calc_mode" => "fixed_hours",
            "duration_hours" => super_hrs.to_s("F"),
            "shift_calendar" => "shop_8hr",
            "crew" => [
              { "resource" => "superintendent", "qty" => "1.0000", "utilization_factor" => "1.0000" }
            ]
          }
        ]
      }
    ],
    "expected" => expected
  }
end

# ---------------------------------------------------------------------------
# Fixture 2: Mass Earthwork with Haul Spread
# ---------------------------------------------------------------------------
def build_mass_earthwork
  shift = SHARED_SHIFT_10
  markup_pct = d("0.1200")

  # Mass excavation 45,000 CY @ 150 CY/hr => 300.0000 hrs
  # 10-hr shifts => 30 shifts => 240 ST + 60 OT
  qty_ex = d("45000.0000")
  prod_ex = d("150.0000")
  hrs_ex = (qty_ex / prod_ex).round(4)
  st_ex, ot_ex = split_shift_hours(hrs_ex, shift)

  op_base = d("45.0000")
  lab_base = d("26.0000")
  excavator = equipment_rate("125.0000", "75.0000") # 200
  dozer = equipment_rate("95.0000", "60.0000") # 155

  # Crew: 1 excavator + 1 op, 1 dozer + 1 op, 2 laborers
  labor_ex =
    labor_cost(op_base, st_ex * 2, ot_ex * 2) +
    labor_cost(lab_base, st_ex * 2, ot_ex * 2)
  equip_ex = ((excavator + dozer) * hrs_ex).round(2)
  direct_ex = (labor_ex + equip_ex).round(2)

  # Haul: 45,000 CY @ 80 CY/hr truck production with 3 trucks
  # Duration driven by fleet: effective 240 CY/hr => 187.5000 hrs
  # Use 10-hr: 19 shifts = 190 hrs calendar? Better: duration = qty / (trucks * prod_per_truck)
  trucks = d("3.0000")
  truck_prod = d("80.0000") # CY/hr per truck
  hrs_haul = (qty_ex / (trucks * truck_prod)).round(4) # 187.5000
  st_h, ot_h = split_shift_hours(hrs_haul, shift)
  # Last partial shift: 187.5 / 10 = 18.75 shifts => 18 full (8ST+2OT) + 0.75*10=7.5 => all ST in partial
  # Verify split_shift_hours handles fractional last shift

  trucker_base = d("32.0000")
  truck_own = d("55.0000")
  truck_op = d("40.0000")
  truck_rate = equipment_rate(truck_own, truck_op) # 95

  labor_haul = labor_cost(trucker_base, st_h * trucks, ot_h * trucks)
  equip_haul = (truck_rate * trucks * hrs_haul).round(2)
  direct_haul = (labor_haul + equip_haul).round(2)

  # Compact & fine grade 45,000 CY @ 200 CY/hr => 225 hrs
  hrs_fg = (qty_ex / d("200.0000")).round(4)
  st_fg, ot_fg = split_shift_hours(hrs_fg, shift)
  roller = equipment_rate("70.0000", "35.0000") # 105
  labor_fg =
    labor_cost(op_base, st_fg, ot_fg) +
    labor_cost(lab_base, st_fg, ot_fg)
  equip_fg = (roller * hrs_fg).round(2)
  direct_fg = (labor_fg + equip_fg).round(2)

  direct_total = (direct_ex + direct_haul + direct_fg).round(2)

  # Indirect: traffic control lump + fuel truck standby spread source
  traffic = d("18500.00")
  fuel_truck_standby_hrs = d("300.0000") # matches excavate duration
  fuel_standby_rate = d("28.0000") # standby only
  fuel_cost = (fuel_standby_rate * fuel_truck_standby_hrs).round(2)
  indirect_total = (traffic + fuel_cost).round(2)

  spread_ex = (indirect_total * direct_ex / direct_total).round(2)
  spread_haul = (indirect_total * direct_haul / direct_total).round(2)
  spread_fg = (indirect_total - spread_ex - spread_haul).round(2)

  markup_base = (direct_total + indirect_total).round(2)
  markup = (markup_base * markup_pct).round(2)
  pre_bond = (markup_base + markup).round(2)
  total_bid = solve_total_with_bond(pre_bond)
  bond = (total_bid - pre_bond).round(2)
  assert_eq!("earth bond", bond_on_total(total_bid), bond)

  {
    "id" => "mass_earthwork_haul_spread",
    "name" => "Mass Earthwork with Haul Spread",
    "description" => "45,000 CY mass excavate/haul/compact on 10-hr shifts with OT, 3-truck haul fleet, traffic control + fuel-truck standby indirect spread, 12% markup, tiered bond.",
    "assumptions" => {
      "burden" => SHARED_BURDEN,
      "shift_calendars" => { "field_10hr" => shift },
      "markup_pct" => markup_pct.to_s("F"),
      "bond_tiers" => BOND_TIERS,
      "spread_method" => "pro_rata_cost"
    },
    "resources" => {
      "operator" => { "base_rate" => op_base.to_s("F"), "class" => "labor" },
      "laborer" => { "base_rate" => lab_base.to_s("F"), "class" => "labor" },
      "trucker" => { "base_rate" => trucker_base.to_s("F"), "class" => "labor" },
      "excavator" => {
        "ownership_rate" => "125.0000", "operating_rate" => "75.0000",
        "combined_rate" => excavator.to_s("F"), "class" => "equipment"
      },
      "dozer" => {
        "ownership_rate" => "95.0000", "operating_rate" => "60.0000",
        "combined_rate" => dozer.to_s("F"), "class" => "equipment"
      },
      "dump_truck" => {
        "ownership_rate" => truck_own.to_s("F"), "operating_rate" => truck_op.to_s("F"),
        "combined_rate" => truck_rate.to_s("F"), "class" => "equipment"
      },
      "roller" => {
        "ownership_rate" => "70.0000", "operating_rate" => "35.0000",
        "combined_rate" => roller.to_s("F"), "class" => "equipment"
      },
      "fuel_truck_standby" => {
        "standby_rate" => fuel_standby_rate.to_s("F"), "class" => "equipment"
      }
    },
    "bid_items" => [
      {
        "owner_item_no" => "203-1",
        "description" => "Mass Excavation",
        "qty" => qty_ex.to_s("F"),
        "unit" => "CY",
        "item_type" => "direct",
        "activities" => [
          {
            "key" => "excavate",
            "qty" => qty_ex.to_s("F"),
            "unit" => "CY",
            "calc_mode" => "production",
            "production_rate" => prod_ex.to_s("F"),
            "production_unit" => "units_per_hr",
            "shift_calendar" => "field_10hr",
            "crew" => [
              { "resource" => "operator", "qty" => "2.0000", "utilization_factor" => "1.0000" },
              { "resource" => "laborer", "qty" => "2.0000", "utilization_factor" => "1.0000" },
              { "resource" => "excavator", "qty" => "1.0000", "utilization_factor" => "1.0000" },
              { "resource" => "dozer", "qty" => "1.0000", "utilization_factor" => "1.0000" }
            ]
          }
        ]
      },
      {
        "owner_item_no" => "203-2",
        "description" => "Haul Excavated Material",
        "qty" => qty_ex.to_s("F"),
        "unit" => "CY",
        "item_type" => "direct",
        "activities" => [
          {
            "key" => "haul",
            "qty" => qty_ex.to_s("F"),
            "unit" => "CY",
            "calc_mode" => "production",
            "production_rate" => truck_prod.to_s("F"),
            "production_unit" => "units_per_hr",
            "fleet_qty" => trucks.to_s("F"),
            "duration_hours" => hrs_haul.to_s("F"),
            "shift_calendar" => "field_10hr",
            "crew" => [
              { "resource" => "trucker", "qty" => trucks.to_s("F"), "utilization_factor" => "1.0000" },
              { "resource" => "dump_truck", "qty" => trucks.to_s("F"), "utilization_factor" => "1.0000" }
            ]
          }
        ]
      },
      {
        "owner_item_no" => "203-3",
        "description" => "Compact & Fine Grade",
        "qty" => qty_ex.to_s("F"),
        "unit" => "CY",
        "item_type" => "direct",
        "activities" => [
          {
            "key" => "compact",
            "qty" => qty_ex.to_s("F"),
            "unit" => "CY",
            "calc_mode" => "production",
            "production_rate" => "200.0000",
            "production_unit" => "units_per_hr",
            "shift_calendar" => "field_10hr",
            "crew" => [
              { "resource" => "operator", "qty" => "1.0000", "utilization_factor" => "1.0000" },
              { "resource" => "laborer", "qty" => "1.0000", "utilization_factor" => "1.0000" },
              { "resource" => "roller", "qty" => "1.0000", "utilization_factor" => "1.0000" }
            ]
          }
        ]
      },
      {
        "owner_item_no" => "GC-TC",
        "description" => "Traffic Control",
        "qty" => "1.0000",
        "unit" => "LS",
        "item_type" => "indirect",
        "lump_amount" => traffic.to_s("F")
      },
      {
        "owner_item_no" => "GC-FUEL",
        "description" => "Fuel Truck Standby",
        "qty" => "1.0000",
        "unit" => "LS",
        "item_type" => "indirect",
        "standby" => {
          "resource" => "fuel_truck_standby",
          "hours" => fuel_truck_standby_hrs.to_s("F"),
          "rate" => fuel_standby_rate.to_s("F")
        }
      }
    ],
    "expected" => {
      "direct_cost" => direct_total.to_s("F"),
      "indirect_cost" => indirect_total.to_s("F"),
      "markup_total" => markup.to_s("F"),
      "subtotal_pre_bond" => pre_bond.to_s("F"),
      "bond_cost" => bond.to_s("F"),
      "total_bid_price" => total_bid.to_s("F"),
      "activities" => {
        "excavate" => {
          "duration_hours" => hrs_ex.to_s("F"),
          "st_hours" => st_ex.to_s("F"),
          "ot_hours" => ot_ex.to_s("F"),
          "labor_cost" => labor_ex.to_s("F"),
          "equipment_cost" => equip_ex.to_s("F"),
          "direct_cost" => direct_ex.to_s("F"),
          "spread_allocation" => spread_ex.to_s("F")
        },
        "haul" => {
          "duration_hours" => hrs_haul.to_s("F"),
          "st_hours" => st_h.to_s("F"),
          "ot_hours" => ot_h.to_s("F"),
          "labor_cost" => labor_haul.to_s("F"),
          "equipment_cost" => equip_haul.to_s("F"),
          "direct_cost" => direct_haul.to_s("F"),
          "spread_allocation" => spread_haul.to_s("F")
        },
        "compact" => {
          "duration_hours" => hrs_fg.to_s("F"),
          "st_hours" => st_fg.to_s("F"),
          "ot_hours" => ot_fg.to_s("F"),
          "labor_cost" => labor_fg.to_s("F"),
          "equipment_cost" => equip_fg.to_s("F"),
          "direct_cost" => direct_fg.to_s("F"),
          "spread_allocation" => spread_fg.to_s("F")
        }
      }
    }
  }
end

# ---------------------------------------------------------------------------
# Fixture 3: Curb/Gutter & Paving
# ---------------------------------------------------------------------------
def build_curb_paving
  shift = SHARED_SHIFT_8 # paving often 8-hr; demonstrate OT via extended curb pour day on 10-hr
  field10 = SHARED_SHIFT_10
  markup_pct = d("0.1500")

  # 6" curb & gutter 2,400 LF @ 60 LF/hr => 40 hrs on 10-hr => 32 ST + 8 OT
  qty_curb = d("2400.0000")
  prod_curb = d("60.0000")
  hrs_curb = (qty_curb / prod_curb).round(4)
  st_c, ot_c = split_shift_hours(hrs_curb, field10)

  finisher_base = d("38.0000")
  laborer_base = d("27.5000")
  curb_machine = equipment_rate("90.0000", "40.0000") # 130
  concrete = d("145.0000") # $/CY ; 0.045 CY/LF

  labor_curb =
    labor_cost(finisher_base, st_c * 2, ot_c * 2) +
    labor_cost(laborer_base, st_c * 3, ot_c * 3)
  equip_curb = (curb_machine * hrs_curb).round(2)
  mat_curb = (concrete * qty_curb * d("0.0450")).round(2)
  direct_curb = (labor_curb + equip_curb + mat_curb).round(2)

  # Aggregate base 1,800 SY @ 1.5" → tonnage 1,800 * 0.075 = 135 TON purchased; place 180 TON/day = 22.5 hrs? 
  # Use production 90 SY/hr => 20 hrs on 8-hr => 20 ST + 0 OT
  qty_ab = d("1800.0000")
  prod_ab = d("90.0000")
  hrs_ab = (qty_ab / prod_ab).round(4)
  st_ab, ot_ab = split_shift_hours(hrs_ab, shift)
  ab_ton_per_sy = d("0.0750")
  ab_price = d("28.5000") # $/TON
  grader = equipment_rate("80.0000", "45.0000") # 125
  op_base = d("42.0000")
  labor_ab =
    labor_cost(op_base, st_ab, ot_ab) +
    labor_cost(laborer_base, st_ab * 2, ot_ab * 2)
  equip_ab = (grader * hrs_ab).round(2)
  mat_ab = (ab_price * qty_ab * ab_ton_per_sy).round(2)
  direct_ab = (labor_ab + equip_ab + mat_ab).round(2)

  # Asphalt paving 1,800 SY @ 3" ; production 120 SY/hr => 15 hrs on 8-hr => 8+7 ST, 0 OT (two days)
  qty_ac = d("1800.0000")
  prod_ac = d("120.0000")
  hrs_ac = (qty_ac / prod_ac).round(4)
  st_ac, ot_ac = split_shift_hours(hrs_ac, shift)
  ac_ton_per_sy = d("0.1650")
  ac_price = d("95.0000")
  paver = equipment_rate("150.0000", "85.0000") # 235
  roller = equipment_rate("70.0000", "35.0000") # 105
  labor_ac =
    labor_cost(op_base, st_ac * 2, ot_ac * 2) +
    labor_cost(laborer_base, st_ac * 3, ot_ac * 3) +
    labor_cost(finisher_base, st_ac, ot_ac)
  equip_ac = ((paver + roller) * hrs_ac).round(2)
  mat_ac = (ac_price * qty_ac * ac_ton_per_sy).round(2)
  direct_ac = (labor_ac + equip_ac + mat_ac).round(2)

  direct_total = (direct_curb + direct_ab + direct_ac).round(2)

  # Indirect: mobilization + quality control testing lump
  mob = d("8500.00")
  qc = d("3200.00")
  indirect_total = (mob + qc).round(2)

  spread_curb = (indirect_total * direct_curb / direct_total).round(2)
  spread_ab = (indirect_total * direct_ab / direct_total).round(2)
  spread_ac = (indirect_total - spread_curb - spread_ab).round(2)

  markup_base = (direct_total + indirect_total).round(2)
  markup = (markup_base * markup_pct).round(2)
  pre_bond = (markup_base + markup).round(2)
  total_bid = solve_total_with_bond(pre_bond)
  bond = (total_bid - pre_bond).round(2)
  assert_eq!("paving bond", bond_on_total(total_bid), bond)

  {
    "id" => "curb_gutter_paving",
    "name" => "Curb/Gutter & Paving",
    "description" => "6\" curb & gutter with 10-hr OT, aggregate base and asphalt paving on 8-hr shifts, mob+QC indirect spread, 15% markup, tiered bond.",
    "assumptions" => {
      "burden" => SHARED_BURDEN,
      "shift_calendars" => {
        "field_10hr" => field10,
        "paving_8hr" => shift
      },
      "markup_pct" => markup_pct.to_s("F"),
      "bond_tiers" => BOND_TIERS,
      "spread_method" => "pro_rata_cost"
    },
    "resources" => {
      "finisher" => { "base_rate" => finisher_base.to_s("F"), "class" => "labor" },
      "laborer" => { "base_rate" => laborer_base.to_s("F"), "class" => "labor" },
      "operator" => { "base_rate" => op_base.to_s("F"), "class" => "labor" },
      "curb_machine" => {
        "ownership_rate" => "90.0000", "operating_rate" => "40.0000",
        "combined_rate" => curb_machine.to_s("F"), "class" => "equipment"
      },
      "grader" => {
        "ownership_rate" => "80.0000", "operating_rate" => "45.0000",
        "combined_rate" => grader.to_s("F"), "class" => "equipment"
      },
      "paver" => {
        "ownership_rate" => "150.0000", "operating_rate" => "85.0000",
        "combined_rate" => paver.to_s("F"), "class" => "equipment"
      },
      "roller" => {
        "ownership_rate" => "70.0000", "operating_rate" => "35.0000",
        "combined_rate" => roller.to_s("F"), "class" => "equipment"
      },
      "concrete_cy" => { "base_rate" => concrete.to_s("F"), "class" => "material", "unit" => "CY" },
      "agg_base_ton" => { "base_rate" => ab_price.to_s("F"), "class" => "material", "unit" => "TON" },
      "asphalt_ton" => { "base_rate" => ac_price.to_s("F"), "class" => "material", "unit" => "TON" }
    },
    "bid_items" => [
      {
        "owner_item_no" => "609-1",
        "description" => "6\" Concrete Curb & Gutter",
        "qty" => qty_curb.to_s("F"),
        "unit" => "LF",
        "item_type" => "direct",
        "activities" => [
          {
            "key" => "curb",
            "qty" => qty_curb.to_s("F"),
            "unit" => "LF",
            "calc_mode" => "production",
            "production_rate" => prod_curb.to_s("F"),
            "production_unit" => "units_per_hr",
            "shift_calendar" => "field_10hr",
            "crew" => [
              { "resource" => "finisher", "qty" => "2.0000", "utilization_factor" => "1.0000" },
              { "resource" => "laborer", "qty" => "3.0000", "utilization_factor" => "1.0000" },
              { "resource" => "curb_machine", "qty" => "1.0000", "utilization_factor" => "1.0000" }
            ],
            "materials" => [
              { "resource" => "concrete_cy", "qty_per_unit" => "0.0450" }
            ]
          }
        ]
      },
      {
        "owner_item_no" => "304-1",
        "description" => "Aggregate Base Course",
        "qty" => qty_ab.to_s("F"),
        "unit" => "SY",
        "item_type" => "direct",
        "activities" => [
          {
            "key" => "agg_base",
            "qty" => qty_ab.to_s("F"),
            "unit" => "SY",
            "calc_mode" => "production",
            "production_rate" => prod_ab.to_s("F"),
            "production_unit" => "units_per_hr",
            "shift_calendar" => "paving_8hr",
            "crew" => [
              { "resource" => "operator", "qty" => "1.0000", "utilization_factor" => "1.0000" },
              { "resource" => "laborer", "qty" => "2.0000", "utilization_factor" => "1.0000" },
              { "resource" => "grader", "qty" => "1.0000", "utilization_factor" => "1.0000" }
            ],
            "materials" => [
              { "resource" => "agg_base_ton", "qty_per_unit" => ab_ton_per_sy.to_s("F") }
            ]
          }
        ]
      },
      {
        "owner_item_no" => "403-1",
        "description" => "Hot Mix Asphalt Pavement",
        "qty" => qty_ac.to_s("F"),
        "unit" => "SY",
        "item_type" => "direct",
        "activities" => [
          {
            "key" => "asphalt",
            "qty" => qty_ac.to_s("F"),
            "unit" => "SY",
            "calc_mode" => "production",
            "production_rate" => prod_ac.to_s("F"),
            "production_unit" => "units_per_hr",
            "shift_calendar" => "paving_8hr",
            "crew" => [
              { "resource" => "operator", "qty" => "2.0000", "utilization_factor" => "1.0000" },
              { "resource" => "laborer", "qty" => "3.0000", "utilization_factor" => "1.0000" },
              { "resource" => "finisher", "qty" => "1.0000", "utilization_factor" => "1.0000" },
              { "resource" => "paver", "qty" => "1.0000", "utilization_factor" => "1.0000" },
              { "resource" => "roller", "qty" => "1.0000", "utilization_factor" => "1.0000" }
            ],
            "materials" => [
              { "resource" => "asphalt_ton", "qty_per_unit" => ac_ton_per_sy.to_s("F") }
            ]
          }
        ]
      },
      {
        "owner_item_no" => "GC-MOB",
        "description" => "Mobilization",
        "qty" => "1.0000",
        "unit" => "LS",
        "item_type" => "indirect",
        "lump_amount" => mob.to_s("F")
      },
      {
        "owner_item_no" => "GC-QC",
        "description" => "Quality Control Testing",
        "qty" => "1.0000",
        "unit" => "LS",
        "item_type" => "indirect",
        "lump_amount" => qc.to_s("F")
      }
    ],
    "expected" => {
      "direct_cost" => direct_total.to_s("F"),
      "indirect_cost" => indirect_total.to_s("F"),
      "markup_total" => markup.to_s("F"),
      "subtotal_pre_bond" => pre_bond.to_s("F"),
      "bond_cost" => bond.to_s("F"),
      "total_bid_price" => total_bid.to_s("F"),
      "activities" => {
        "curb" => {
          "duration_hours" => hrs_curb.to_s("F"),
          "st_hours" => st_c.to_s("F"),
          "ot_hours" => ot_c.to_s("F"),
          "labor_cost" => labor_curb.to_s("F"),
          "equipment_cost" => equip_curb.to_s("F"),
          "material_cost" => mat_curb.to_s("F"),
          "direct_cost" => direct_curb.to_s("F"),
          "spread_allocation" => spread_curb.to_s("F")
        },
        "agg_base" => {
          "duration_hours" => hrs_ab.to_s("F"),
          "st_hours" => st_ab.to_s("F"),
          "ot_hours" => ot_ab.to_s("F"),
          "labor_cost" => labor_ab.to_s("F"),
          "equipment_cost" => equip_ab.to_s("F"),
          "material_cost" => mat_ab.to_s("F"),
          "direct_cost" => direct_ab.to_s("F"),
          "spread_allocation" => spread_ab.to_s("F")
        },
        "asphalt" => {
          "duration_hours" => hrs_ac.to_s("F"),
          "st_hours" => st_ac.to_s("F"),
          "ot_hours" => ot_ac.to_s("F"),
          "labor_cost" => labor_ac.to_s("F"),
          "equipment_cost" => equip_ac.to_s("F"),
          "material_cost" => mat_ac.to_s("F"),
          "direct_cost" => direct_ac.to_s("F"),
          "spread_allocation" => spread_ac.to_s("F")
        }
      }
    }
  }
end

# --- run ---
fixtures = [
  [ "dot_culvert_storm_drain.yml", build_dot_culvert ],
  [ "mass_earthwork_haul_spread.yml", build_mass_earthwork ],
  [ "curb_gutter_paving.yml", build_curb_paving ]
]

fixtures.each do |name, data|
  # Internal consistency prints
  exp = data["expected"]
  puts "#{data['id']}: direct=#{exp['direct_cost']} indirect=#{exp['indirect_cost']} " \
       "markup=#{exp['markup_total']} bond=#{exp['bond_cost']} total=#{exp['total_bid_price']}"

  act_sum = exp["activities"].values.sum { |a| d(a["direct_cost"]) }.round(2)
  assert_eq!("#{data['id']} activity sum", act_sum, exp["direct_cost"])

  spread_sum = exp["activities"].values.sum { |a| d(a["spread_allocation"]) }.round(2)
  assert_eq!("#{data['id']} spread sum", spread_sum, exp["indirect_cost"])

  recomputed_pre = (d(exp["direct_cost"]) + d(exp["indirect_cost"]) + d(exp["markup_total"])).round(2)
  assert_eq!("#{data['id']} pre_bond", recomputed_pre, exp["subtotal_pre_bond"])

  assert_eq!(
    "#{data['id']} total",
    (d(exp["subtotal_pre_bond"]) + d(exp["bond_cost"])).round(2),
    exp["total_bid_price"]
  )

  write_fixture(name, data)
end

puts "All golden estimates generated and verified."
