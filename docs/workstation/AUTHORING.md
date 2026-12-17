# Authoring a bid

## Setup

Run `bin/rails db:migrate`, rebuild both assets and restart Rails so existing processes see the new columns. Profit and tax assumptions and stored profit amounts default to zero. Existing frozen summaries do not need a recalculation. A tenant still needs a published company kit, which may be empty. Proposal generation needs a proposal template on that kit.

## Workstation controls

1. Choose **Bids → New bid**, enter the project and pin a published kit. Open **Edit** with Insert, Alt+I or Shift+F10. Right-click a grid cell or explorer row to target it. Existing named layouts retain their tool list. Use **More** or **Layout** to access or pin the new tools.
2. Use **New bid item** to enter an owner number, description, quantity, unit and type. A direct item contributes to the base bid. A priced alternate stays separate. An indirect item accepts either a lump sum or detailed activities. Leave the lump sum blank to develop activities.
3. Select an item and use **New activity**. Production uses units per hour. Fixed hours takes the entered duration. Quantity as hours uses the activity quantity. Activity quantity starts with the owner's quantity and can then be edited independently.
4. Select the activity to add individual resources or append a crew. Crew assignments copy members from the pinned kit. Edit or remove individual members in the estimate. Labor uses the snapshotted burden and shift rules. Equipment uses ownership plus operating rate or standby. Material quantity is consumption per activity unit. Waste uses percentage points and utilization is a factor. Manual trucking and subcontract entries use total units times unit rate.
5. In **Quotes**, create a package, compare offers and record a decision. Back on the activity, select **New resource → subcontract → Awarded quote**. This explicitly copies one awarded amount and records its source in the rationale. Subsequent quote decisions do not rewrite the copied resource. Review any self-perform costs to avoid double counting.
6. **Copy tree** remembers a row within the active revision. **Paste tree** copies the current saved subtree under the selected compatible parent. A copied bid item needs a new owner number. **Move up/down** changes sibling order. Structural changes return to the unsorted detail view. **Delete row** requires a second confirmation and removes descendants.
7. **Pricing** controls cost or labor spreading, markup, profit, tax and bond. Enter fractional rates such as 0.05 for 5%. Choose a flat bond, keep the existing schedule or restore the standard three tiers. Use the inspector or inline grid to enter sold unit prices. Review the balanced prices, spread allocations and signed variance on **Summary**. The existing engine reports sold-price variance separately from the balanced bid total.
8. Run **Assist → Outlier scan**. Review results and decide whether to apply suggestions. Apply any proposal prose before freezing. Under **Revision**, freeze the checked estimate and export the winning budget. Use **Proposals** for the customer document.

A grid conflict means another save changed the revision. Reload and review before repeating an edit. An uncertain save also requires reloading. Do not repeat an insert until you verify whether it succeeded.

## Independent acceptance case

The request suite in `spec/requests/utility_authoring_spec.rb` starts from a new company kit with no assemblies or rates. The rates below are synthetic test inputs. The three 100 LF scopes use the same assumptions to make the allocations reproducible.

| Input or calculation | Expected amount |
| --- | ---: |
| Each of water, sanitary and storm at 20 LF/hour | 5 hours |
| Operator at $40/hour plus equipment at $80/hour | $600 per scope |
| Pipe at $10/LF plus one $100 haul | $1,100 per scope |
| Storm testing awarded at $300 against $350 | $300 |
| Three scopes at $1,700 plus testing | $5,400 |
| Optional 100 LF extension excluded from base | $1,700 |
| Mobilization spread equally by labor dollars | $600 total, $200 each |
| 10% markup and 5% profit on $6,000 | $600 and $300 |
| 5% tax on $6,900 | $345 |
| Bond on total at 1% | $73.18 |
| $7,245 divided by 0.99 | **$7,318.18** |

Water and sanitary each receive $1,900 of the $6,000 cost base. The storm share is $2,200. Rounding the corresponding dollar allocations to cents before dividing by 100 gives balanced unit prices of $23.1742, $23.1742 and $26.8333. The suite checks the risk scan, freeze, exported total, proposal HTML and attachment. Rails test mode uses the existing PDF stub.

Run the optional Chromium checks against a disposable local demo tenant. The second script creates a new bid and leaves it there for inspection.

```sh
PORT=3012 CHROMIUM=/usr/bin/chromium python script/check_workstation.py
PORT=3012 CHROMIUM=/usr/bin/chromium python script/check_authoring.py
```

[Chromium pricing dialog at 1366 × 768](pricing.png)
