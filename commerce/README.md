# Commerce import file

`products.csv` is the single product list behind [PRODUCT-CATALOG-A-Z.md](../PRODUCT-CATALOG-A-Z.md), shaped so it can be loaded into QuickBooks, Stripe and Shopify. The eight free rows were added to QuickBooks on December 18, 2026, at $0. Nothing else in it has been created in any store or accounting system yet.

## Columns

| Column | Meaning |
|---|---|
| `sku` | Stable ID. Uses the owner's own codes (PSC-002, APP-01, MUS-01) where they exist |
| `name` | Product name as it appears in the catalog |
| `family` | Product family |
| `item_type` | QuickBooks item type: `Service` or `NonInventory` |
| `description` | One-line, customer-safe description |
| `draft_price_range_usd` | The owner's draft range from the Product Lineup (August 23, 2026), or TBD |
| `price_usd` | Blank until the owner sets a price. Free items are `0` |
| `proposed_tier` | Free or paid proposal; the owner decides |
| `channels` | Where it would be sold or given away |
| `next_gate` | Next gate in the Keelport A–Z Completion Runbook |
| `status` | `draft`, `released` or `concept` |

## Going live, in order

1. The owner fills in `price_usd` for each paid row.
2. **QuickBooks:** create each row as a product/service item (name, type, description, price).
3. **Stripe:** authorize the connector, then create one product and price per paid row, starting in test mode, as BSFJ Studio's `.env.example` sets out.
4. **Shopify:** sign in again, then create each row as a draft product. Free downloads stay at price 0.
5. **App Store Connect:** the three AR Infusion memberships get product IDs and prices there, never in source control.

Each row goes live only after its `next_gate` reaches Z. The Keelport payment gate applies throughout: "Do not move money without configured provider access, customer consent, and legal review where required."
