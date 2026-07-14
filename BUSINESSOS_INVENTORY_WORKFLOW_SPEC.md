# BusinessOS Inventory Workflow Specification

**Specification Version:** 1.0 Draft  
**Product:** BusinessOS Inventory Community Edition  
**Architecture:** Offline-first, event-driven, privacy-first  
**Status:** Architecture review before implementation

---

# BusinessOS Engine Philosophy

BusinessOS is powered by the BusinessOS Engine.

Every business action must be executed by the Engine.

User interfaces exist to collect information, present choices, display results, and request confirmation from the user.

The Engine validates data, applies business rules, creates Business Events, updates inventory, calculates reports, and protects business integrity.

BusinessOS should never rely on a screen or button to enforce business logic.

Every workflow—including receiving stock, barcode scanning, camera scanning, quick add, purchase orders, sales, payments, returns, expenses, adjustments, and future BusinessOS products—must communicate with the same Engine.

The Engine is the single source of truth.

Inventory, reports, analytics, dashboards, and future cloud synchronization must be derived from Engine records rather than manually maintained totals.

BusinessOS should never allow business value to disappear without an explanation.

Every increase or decrease in inventory, cash, expenses, returns, damages, shortages, discounts, and adjustments must be represented by a documented Business Event.

User interfaces may change over time.

The Engine must remain stable.

---

## Design Principle

Design the workflow first.

Design the Engine second.

Design the user interface last.

The workflow defines the Engine.

The Engine defines the user interface.

Every new BusinessOS feature must follow this order to ensure consistency, maintainability, and business safety.

### BusinessOS Golden Rule

If a workflow cannot be clearly explained on paper, it should not be coded yet.

---

# Product Mission

BusinessOS Inventory helps retailers, small shops, resellers, collectors, and informal businesses receive, identify, track, sell, return, and audit stock with minimal manual entry.

The system must adapt to how inventory enters and leaves a business rather than forcing every user through one generic form.

Business owners should spend their time running their businesses—not reconciling spreadsheets or wondering whether their numbers are correct. BusinessOS exists to do that work for them.

---

# BusinessOS Principles

BusinessOS should reduce work rather than create work.

Manual entry should be minimized whenever a safer automated method is available.

Scanning should generally be preferred over typing.

Phone-camera scanning must remain available to businesses that do not own dedicated scanner hardware.

Automation must never reduce accuracy or remove necessary user confirmation.

Every important calculation must be performed by the Engine.

Users should confirm business decisions rather than perform calculations manually.

The system must distinguish between what is expected, what was detected, what was accepted, and what became available inventory.

BusinessOS must adapt to different industries without changing its core architecture.

Safety is more important than speed.

Clarity is more important than complexity.

A fast workflow that produces unreliable records is not acceptable.

The system must avoid dead ends. Unknown products, unknown barcodes, missing purchase orders, and unavailable camera permissions must always have safe fallback paths.

---

# Core Safety Principle

BusinessOS should never allow business value to disappear without an explanation.

Every stock increase, decrease, correction, return, damage, shortage, sale, refund, discount, and expense must create a traceable Business Event.

Completed historical events must not be silently rewritten or deleted.

Corrections must create documented correction or reversal events that reference the original event.

BusinessOS must prevent inventory from being added or subtracted twice when an operation is retried.

A scan alone must never permanently change inventory.

A cart alone is not a completed sale.

An expected delivery is not available inventory.

A detected product is not accepted stock until the receiving workflow confirms it.

---

# Core Business Flow

Purchase Order / Expected Stock  
→ Receive Stock  
→ Scan, Count, or Enter Delivered Products  
→ Compare Expected and Detected Quantities  
→ Review Exceptions  
→ Accept Sellable Quantity  
→ Create Inventory Transactions  
→ Update Available Stock  
→ Checkout or Record Sale  
→ Confirm Payment  
→ Complete Sale  
→ Return, Damage, Count, or Adjustment  
→ Reports, Exception Center, and Audit Timeline

---

# Supported Business Types

BusinessOS must support:

- Traditional retail shops
- Convenience stores and mini-marts
- Grocery stores
- Pharmacies
- Clothing boutiques
- Beauty-supply stores
- Smoke shops and specialty stores
- Electronics shops
- Hardware stores
- Auto-parts stores
- Pet-supply stores
- Flea-market sellers
- Garage-sale resellers
- Estate-sale resellers
- CD, DVD, game, book, and collector-item sellers
- eBay sellers
- Facebook Marketplace sellers
- Vinted sellers
- Instagram, WhatsApp, and social-media sellers
- Businesses receiving planned supplier deliveries
- Businesses receiving unplanned deliveries
- Businesses purchasing mixed resale lots
- Businesses selling unique one-of-one products
- Businesses selling products in cartons, packs, cases, or individual units
- Businesses using dedicated barcode scanners
- Businesses using only a phone camera
- Businesses with or without an existing POS system

---

# Core Domain Architecture

BusinessOS Inventory must separate the following concepts:

1. Catalog Product
2. Stock Item
3. Barcode Mapping
4. Packaging Rule
5. Purchase Order
6. Receiving Session
7. Checkout Session
8. Inventory Count Session
9. Return Session
10. Business Event
11. Inventory Transaction
12. Sale
13. Payment
14. Supplier
15. Reseller Lot
16. Expense
17. Exception
18. Backup

These concepts may be linked, but they must not be treated as the same object.

---

# Catalog Product

A Catalog Product describes what a product is.

Examples:

- Coca-Cola 500 ml
- Peak Milk 400 g
- Michael Jackson — Thriller, US CD release
- Black Nike T-shirt, size medium
- Samsung Galaxy S24, 256 GB

Catalog Product fields may include:

- Catalog product ID
- Product name or title
- Category
- Brand
- Artist, creator, or manufacturer
- Description
- Variant
- Edition
- Size
- Color
- Format
- Release year
- Country
- Label or publisher
- Manufacturer
- Catalog number
- Metadata provider
- Metadata provider record ID
- Catalog image URL
- Match confidence
- Match status
- Created date
- Updated date

Catalog information should not contain business-specific stock quantity or cost information.

---

# Stock Item

An Stock Item describes the product as owned by a specific business.

Stock Item fields may include:

- Stock item ID
- Catalog product ID, when available
- Business-defined product name
- Internal SKU
- Location or shelf
- Condition
- Tested status
- Notes
- Actual item photos
- Cost basis
- Default selling price
- Base unit
- Minimum stock level
- Reorder level
- Available quantity
- Reserved quantity later
- Damaged quantity
- Created date
- Updated date
- Source purchase order
- Source receiving session
- Source reseller lot
- Source manual creation

For unique reseller products, each physical item may have its own Stock Item.

For identical retail products, one Stock Item may represent multiple available base units.

---

# Product Identity

Every product should support:

- Stable product ID
- Product name
- Category
- Brand, artist, creator, publisher, or manufacturer
- Variant or edition
- Format
- One or more barcodes
- Internal SKU
- Catalog number
- Base unit
- Packaging rules
- Catalog metadata
- Catalog image
- Actual item photos
- Metadata source
- Match confidence
- Match status

A barcode must never silently overwrite an existing barcode mapping.

A barcode must not ambiguously select multiple products without user review.

Barcode uniqueness should be enforced within the business unless a documented packaging or catalog exception exists.

External catalog matches must use one of these statuses:

- Unmatched
- Suggested
- User Confirmed
- Manually Created

Match confidence should support:

- High
- Medium
- Low
- Manual
- Unknown

A suggested product match must not be treated as verified until the user confirms it.

---

# Unknown Product Workflow

BusinessOS must never stop a receiving or selling workflow solely because a barcode is unknown.

Unknown-product flow:

Scan Unknown Barcode  
→ Search Local Products  
→ Search Approved Catalog Providers when internet is available  
→ Present Suggested Matches  
→ Match Existing Product  
→ Create New Product  
→ Mark as Unexpected Delivery Item  
→ Continue the Current Session

Fallback choices must include:

- Search by product name
- Search by brand, artist, or title
- Search by catalog number
- Search by SKU
- Photograph product
- Create manually
- Save barcode for later review
- Cancel the scan without changing stock

An unknown scan must not automatically create available inventory.

---

# Units and Packaging

Inventory must use one base unit internally.

Examples:

- 1 piece = 1 base unit
- 1 bottle = 1 base unit
- 1 pack = 6 base units
- 1 carton = 24 base units
- 1 case = 48 base units

BusinessOS should calculate packaging conversions automatically.

Example:

4 cartons × 24 units = 96 expected base units

Packaging rules should contain:

- Packaging rule ID
- Product ID
- Package name
- Number of base units
- Package barcode, when available
- Active status
- Confirmation status
- Created date
- Updated date

Unit and carton barcodes may be different and must map to the correct packaging conversion.

When a carton barcode is scanned, BusinessOS must show what the scan represents.

Example:

Peak Milk Carton Detected  
1 carton = 24 units  
Receiving quantity will increase by 24 detected units

The user must be able to undo the scan.

---

# Business Events

Every significant action inside BusinessOS creates a Business Event.

Business Events describe what happened inside the business.

Examples include:

- Product Created
- Product Updated
- Barcode Mapped
- Packaging Rule Created
- Purchase Order Created
- Purchase Order Submitted
- Purchase Order Confirmed
- Purchase Order Canceled
- Receiving Started
- Product Scanned
- Unknown Barcode Detected
- Stock Accepted
- Stock Rejected
- Supplier Shortage Recorded
- Excess Delivery Recorded
- Damage Recorded
- Quick Add Completed
- Reseller Lot Created
- Checkout Started
- Product Added to Cart
- Payment Confirmed
- Sale Completed
- Sale Canceled
- Return Recorded
- Refund Recorded
- Inventory Count Completed
- Inventory Adjustment Approved
- Expense Added
- Backup Exported
- Backup Restored

Business Events must be immutable after completion.

Corrections must not overwrite previous events.

Instead, BusinessOS creates a new correcting or reversing event that references the original event.

Business Events should contain:

- Event ID
- Event type
- Event status
- Source session ID
- Related product IDs
- Related transaction IDs
- Related sale or purchase-order ID
- Timestamp
- Reason
- Notes
- Device ID later
- User ID later
- Business location or branch later
- Metadata
- Reversal event ID, when applicable
- Original event ID, when correcting another event

Inventory, reports, analytics, dashboards, exception detection, and future synchronization should derive from Business Events and their resulting transactions.

---

# Session Architecture

Multi-step business workflows must occur inside Sessions.

A Session groups temporary actions before they are committed permanently.

Session types include:

- Receiving Session
- Quick Add Session
- Reseller Lot Session
- Checkout Session
- Bulk Sale Session
- Return Session
- Inventory Count Session
- Stock Adjustment Session
- Import Session
- Invoice Scan Session later

Common Session statuses:

- Draft
- Open
- Paused
- Awaiting Review
- Awaiting Confirmation
- Completed
- Canceled
- Failed

Sessions must support:

- Save and continue
- Pause
- Resume
- Review
- Cancel
- Undo Last Action
- Safe retry
- Unique session ID
- Local persistence
- Recovery after app restart where appropriate

A canceled Session must not create permanent stock movements unless a documented partial commit already occurred.

---

# Ways to Receive Stock

## 1. Purchase Order

A Purchase Order is created before a planned delivery arrives.

It records what the business expects to receive.

Purchase Order fields may include:

- Purchase-order ID
- Supplier ID
- Supplier name
- Order number
- External invoice or quotation number
- Order date
- Expected delivery date
- Currency
- Ordered products
- Ordered quantities
- Packaging
- Unit cost
- Expected total cost
- Tax later
- Delivery charge later
- Notes
- Status

Purchase Order statuses:

- Draft
- Ordered
- Confirmed
- In Transit
- Partially Delivered
- Fully Delivered
- Closed
- Canceled

Creating or confirming a Purchase Order must not increase available inventory.

Expected stock must remain separate from available stock.

---

## 2. Receive Against Purchase Order

When goods arrive, the user opens the relevant Purchase Order and starts a Receiving Session.

The receiving workflow should:

- Display expected products
- Display expected packaging
- Accept phone-camera scans
- Accept USB scanner input
- Accept Bluetooth scanner input
- Accept manual barcode entry
- Accept manual quantity entry
- Count scanned cartons and individual units
- Compare ordered and detected quantities
- Identify unknown products
- Identify unexpected products
- Separate accepted and non-accepted quantities
- Detect shortages
- Detect excess deliveries
- Detect damaged products
- Detect rejected products
- Keep outstanding quantities open where appropriate
- Update inventory only after acceptance

---

## 3. Quick Add

Quick Add supports businesses receiving only a few products or adding stock already on hand.

Quick Add must use the same Engine and Inventory Transaction rules as other receiving methods.

Quick Add should support:

- Product search
- Product creation
- Barcode scan
- Phone-camera scan
- Manual barcode entry
- Product name
- Category
- Cost
- Selling price
- Quantity
- Condition
- Tested status
- Notes
- Actual photos
- Catalog matching where available

Quick Add must create a completed receiving or adjustment event rather than directly changing a dashboard quantity.

---

## 4. Reseller Lot / Mixed Purchase

The Reseller Lot workflow supports garage sales, flea markets, estate sales, personal collections, auctions, and mixed-product purchases.

A Reseller Lot may contain unrelated or unique products.

It should track:

- Reseller-lot ID
- Source name
- Source type
- Purchase date
- General location
- Total lot cost
- Number of items
- Notes
- Cost-allocation method
- Individual scans
- Individual photos
- Product suggestions
- Condition
- Tested status
- Selling-price estimate later
- Catalog matches
- Unmatched items

Cost-allocation options may include:

- Equal allocation
- Manual allocation
- Weighted allocation later

Example:

Total lot cost: $60  
Number of items: 42  
Equal allocated cost: $1.43 per item, subject to rounding

The user must be able to manually change the allocated cost of higher-value items.

---

## 5. Unplanned Delivery

An Unplanned Delivery is stock received without a previously created Purchase Order.

The workflow should allow the user to:

- Select or create a supplier
- Enter invoice number
- Enter delivery date
- Scan products
- Enter quantities
- Record cost
- Record damage
- Record notes
- Review the delivery
- Accept sellable stock

BusinessOS may offer to create a completed Purchase Order record from the delivery for audit consistency.

---

## 6. Spreadsheet Import

A future workflow for CSV and spreadsheet inventory.

The import must include:

- File validation
- Column mapping
- Preview
- Duplicate detection
- Product matching
- Error reporting
- Import Session
- Review before commit
- Idempotent import
- Rollback or documented reversal

---

## 7. AI Invoice Import

A future workflow for reading supplier invoices from images or documents.

AI-extracted information must be treated as suggested data.

The user must review and confirm:

- Supplier
- Invoice number
- Products
- Packaging
- Quantities
- Costs
- Totals
- Tax
- Delivery charges

AI extraction must never automatically increase available stock without review and acceptance.

---

# Scanner Architecture

Every barcode workflow must support:

- USB HID keyboard scanner
- Bluetooth HID keyboard scanner
- Phone camera
- Manual barcode entry
- Advanced device integrations later

All input methods must feed one shared Scanner Engine.

Scanner flow:

Scan Detected  
→ Normalize Barcode  
→ Validate Barcode Format  
→ Identify Product  
→ Identify Packaging Rule  
→ Determine Current Scanner Mode  
→ Add Result to Temporary Session  
→ Recalculate Session Totals  
→ Display Confirmation or Exception  
→ Review  
→ Confirm  
→ Commit Business Events and Inventory Transactions

A scan alone must never permanently change inventory.

---

# Scanner Modes

The same scanner may behave differently depending on the active workflow.

Required Scanner Modes:

## Receiving Mode

A scan adds detected quantity to the active Receiving Session.

It compares the result against expected Purchase Order quantities where available.

## Checkout Mode

A scan adds the product to a temporary Checkout Session or cart.

It must not reduce stock until the sale becomes Completed.

## Inventory Count Mode

A scan increases the counted quantity for a product during an Inventory Count Session.

It does not alter expected inventory until the count is reviewed and an adjustment is approved.

## Product Lookup Mode

A scan displays product information without changing stock or creating a sale.

## Quick Add Mode

A scan helps identify or create a product during Quick Add.

## Return Mode

A scan helps identify the returned product and locate eligible original sales.

The interface must clearly show the active Scanner Mode to prevent confusion.

---

# Hardware Scanner Compatibility

The first hardware compatibility target is scanners operating in USB or Bluetooth HID keyboard mode.

These scanners typically type the barcode and send an Enter or configured suffix.

BusinessOS must provide:

- Scanner test page
- Scanner-ready status
- Last scanned barcode
- Last matched product
- Configurable suffix later
- Scan timeout
- Duplicate cooldown
- Sound feedback
- Visual feedback
- Undo Last Scan
- Manual barcode entry
- Unknown-product fallback

Advanced WebHID or manufacturer-specific integrations may be added later.

---

# Camera Scanning

Phone-camera scanning is a core Community Edition requirement.

Every scanner-based workflow must also be usable with a supported phone camera.

Camera scanning should support:

- Fast camera opening
- Permission handling
- Continuous scanning
- Common UPC and EAN formats
- Code 128 and other useful retail formats
- QR codes where relevant
- Scan sound or vibration
- Visible scan confirmation
- Duplicate-scan cooldown
- Undo Last Scan
- Offline lookup for known local products
- Unknown-barcode fallback
- Carton and unit barcode recognition
- Manual entry fallback
- Graceful handling when camera access is unavailable
- Graceful handling when the browser does not support the preferred scanning method

Camera scanning must not require reopening the camera after every successful scan during receiving, checkout, or inventory counting.

---

# Duplicate Scan Protection

BusinessOS must protect against accidental repeated scans.

Safeguards should include:

- Visible last-scanned product
- Scan timestamp
- Short duplicate cooldown
- Sound or vibration
- Undo Last Scan
- Quantity confirmation where necessary
- Warning when scan rate appears abnormal
- Packaging display
- Session-level scan history

Duplicate protection must not prevent legitimate repeated scanning of multiple identical units.

The design must distinguish accidental rapid duplication from intentional repeated scanning.

---

# Catalog Matching and Product Images

When a product is scanned, BusinessOS may query approved metadata providers.

For CDs and music products, possible providers include:

- MusicBrainz
- Cover Art Archive
- Other approved music-catalog providers

Other product categories may use approved providers added later.

BusinessOS may retrieve:

- Artist
- Title
- Product name
- Release year
- Manufacturer
- Label
- Publisher
- Country
- Format
- Edition
- Catalog number
- Catalog artwork
- Metadata provider record ID

The app must not label catalog artwork as a guaranteed official manufacturer photograph unless the source explicitly provides that assurance.

Preferred labels include:

- Matched Catalog Artwork
- Catalog Image
- Catalog Reference Image
- Community-Verified Release Artwork

Users must confirm suggested matches.

Each Stock Item may contain:

- Catalog image
- Actual seller photos

Catalog images describe the matched product or release.

Actual seller photos represent the physical item, condition, packaging, damage, and completeness of the item being sold.

---

# Receiving Reconciliation

Each Purchase Order line and Receiving Session line should track:

- Ordered quantity
- Previously received quantity
- Scanned or detected quantity
- Accepted quantity
- Damaged quantity
- Rejected quantity
- Excess quantity
- Short quantity
- Outstanding quantity
- Packaging
- Base-unit conversion
- Verification status
- Notes

Example:

Ordered: 96  
Previously received: 0  
Scanned: 96  
Damaged: 2  
Accepted: 94  
Outstanding: 2

BusinessOS must perform all arithmetic automatically.

The user should review exceptions, not calculate them manually.

---

# Verification States

Received stock may use verification states such as:

- Individually Counted
- Scanner Counted
- Package Counted
- Sealed / Not Individually Counted
- Supplier-Declared Quantity
- Partially Verified
- Verification Required
- Disputed

For sealed cartons:

- Expected quantity comes from the Purchase Order or confirmed Packaging Rule
- Received cartons may be accepted using supplier-declared quantity
- The record must show that individual units were not verified
- Later-discovered shortages must create linked Inventory Adjustments
- The original delivery record must remain unchanged

BusinessOS knows what was expected from business records.

BusinessOS knows what was actually present only after an appropriate verification method.

---

# Accepting Received Stock

Scanning detects what physically appears to have arrived.

Acceptance determines what enters sellable inventory.

A detected quantity may be classified as:

- Accepted
- Damaged
- Rejected
- Unexpected
- Excess
- Disputed
- Sealed and unverified

Only accepted quantity becomes available sellable stock.

Damaged or rejected quantity must not be added to available inventory.

---

# Inventory Transactions

Every permanent stock movement creates an immutable Inventory Transaction.

Inventory Transactions represent the quantity effect of a completed Business Event.

Required fields:

- Transaction ID
- Product or Stock Item ID
- Quantity change
- Base unit
- Transaction type
- Source Business Event ID
- Source Session ID
- Timestamp
- Status
- Reason
- Notes
- Original transaction ID when correcting or reversing
- Device or user later
- Branch or location later

Transaction types include:

- Opening stock
- Purchase receipt
- Quick add
- Reseller lot receipt
- Unplanned delivery
- Sale
- Return
- Damage
- Expiration
- Supplier shortage
- Excess delivery
- Stock adjustment
- Inventory-count adjustment
- Transfer later
- Reservation later
- Release of reservation later
- Reversal
- Correction

Available stock should be derived from completed Inventory Transactions.

A cached available quantity may be stored for performance, but the transaction history remains authoritative.

---

# Inventory Balance Rules

BusinessOS should distinguish:

- Expected quantity
- Incoming quantity
- Detected quantity
- Accepted quantity
- Available quantity
- Reserved quantity later
- Damaged quantity
- Returned quantity
- Outstanding quantity

Example:

Ordered: 100  
Accepted: 80  
Sold: 5  
Damaged after receiving: 2  
Available: 73

BusinessOS must not mix ordered or expected stock with available stock.

Negative inventory must be blocked by default.

Controlled exceptions may be added later with explicit permission and documented reason.

---

# Inventory Counts

BusinessOS must support physical inventory verification.

Inventory Count methods include:

- Manual counting
- Hardware barcode scanning
- Phone-camera scanning
- Package counting
- Spreadsheet-assisted counting later

An Inventory Count Session should track:

- Session ID
- Count date
- Location
- Products counted
- Expected quantity
- Counted quantity
- Difference
- Verification method
- Counter identity later
- Notes
- Status

Count workflow:

Start Count  
→ Select Location or Products  
→ Count or Scan  
→ Compare Expected and Actual  
→ Review Differences  
→ Assign Reasons  
→ Approve Adjustments  
→ Create Business Events and Inventory Transactions  
→ Complete Count

Example:

Expected: 200  
Actual: 197  
Difference: -3

BusinessOS must not silently change available inventory to 197.

The user must review and approve a documented adjustment reason.

Inventory Counts must preserve historical expected and counted values.

---

# Selling Workflows

## 1. Quick Sale

Quick Sale supports resellers and businesses without scanners.

The workflow may include:

- Select product
- Enter quantity
- Confirm selling price
- Select sales channel
- Select payment method
- Add customer later
- Add notes
- Confirm payment
- Complete sale

## 2. Barcode Checkout

Scans build a temporary Checkout Session.

Barcode Checkout should support:

- Hardware scanner
- Phone camera
- Manual barcode entry
- Continuous scanning
- Product lookup
- Quantity adjustment
- Remove item
- Undo Last Scan
- Discounts with safeguards
- Payment method
- Payment status
- Receipt generation
- Cancel cart

## 3. Bulk Sale

Bulk Sale supports multiple products and quantities in one sale.

It is suitable for wholesalers, resellers, business customers, and large orders.

## 4. POS Sync

Future integration with compatible external POS systems.

A POS integration must provide a reliable completed-sale or payment-confirmation event before BusinessOS commits permanent stock deductions.

---

# Checkout Sessions

A Checkout Session represents a temporary cart before the sale is completed.

Checkout Session fields may include:

- Checkout Session ID
- Cart items
- Quantities
- Unit prices
- Discounts
- Taxes later
- Payment method
- Payment status
- Customer later
- Sales channel
- Notes
- Created date
- Updated date
- Status

Checkout Session statuses:

- Draft
- Open
- Payment Pending
- Payment Confirmed
- Completed
- Canceled
- Failed
- Abandoned

A Checkout Session must not reduce permanent inventory until it becomes a completed Sale.

---

# Sale and Payment Rules

A cart is not a sale.

A scan is not a sale.

A receipt preview is not a sale.

A sale becomes completed only when an approved completion condition occurs.

Completion conditions may include:

- Cashier confirms payment and taps Complete Sale
- BusinessOS receives payment confirmation from a supported provider
- A compatible POS integration confirms completion
- BusinessOS completes the transaction and generates the final receipt

Sale statuses:

- Draft
- Payment Pending
- Payment Confirmed
- Completed
- Canceled
- Failed
- Refunded
- Partially Returned
- Fully Returned

Inventory decreases only when a Sale becomes Completed.

Receipt generation should generally happen after successful sale completion.

BusinessOS should not attempt to infer completed payment merely because an external printer produced a document.

---

# Selling-Price Protection

BusinessOS should detect potentially harmful sale pricing.

Examples:

- Selling below cost
- Unusually large discount
- Zero-price sale
- Negative price
- Price far below the product’s normal selling price

The Engine should warn the user and require confirmation.

Future role permissions may require manager approval for certain discounts.

Warnings must not silently change the user’s chosen price.

---

# Returns

Returns must reference the original Sale whenever possible.

Return workflow:

Find or Scan Original Sale  
→ Choose Product and Quantity  
→ Select Reason  
→ Enter Refund Amount  
→ Mark Condition  
→ Choose Stock Outcome  
→ Review  
→ Complete Return

Stock outcomes:

- Restockable → Inventory increases
- Damaged → Record loss; no sellable-stock increase
- Exchange → Return plus replacement Sale
- Refund Only → Financial adjustment with a separate stock decision
- Inspection Required → Hold outside sellable inventory until reviewed

Return records should contain:

- Return ID
- Original Sale ID
- Product ID
- Quantity
- Reason
- Refund amount
- Condition
- Stock outcome
- Notes
- Timestamp
- Status

The original Sale must never be erased.

---

# Inventory Adjustments

Inventory Adjustments explain differences not produced by a normal receiving, sale, or return workflow.

Adjustment reasons may include:

- Damaged
- Expired
- Lost
- Stolen
- Found
- Count correction
- Data-entry correction
- Sealed-carton shortage
- Supplier discrepancy
- Testing use
- Promotional giveaway
- Internal use
- Other documented reason

Adjustments must:

- Require a reason
- Create a Business Event
- Create an Inventory Transaction
- Reference the related delivery, sale, or count when applicable
- Preserve the previous history
- Support documented reversal

Nothing should simply disappear from inventory.

---

# Expenses

Expenses are Business Events and should remain separate from Inventory Transactions unless they directly affect inventory cost.

Expense fields may include:

- Expense ID
- Title
- Category
- Amount
- Currency
- Date
- Supplier or payee later
- Notes
- Receipt image later
- Related purchase order later
- Status

Expenses may affect net profit reporting but must not automatically alter stock quantity.

---

# Duplicate and Retry Protection

Every committed Event, Session, Transaction, Sale, Return, Import, and Delivery must have a unique ID.

Saving or retrying the same operation must not:

- Add stock twice
- Subtract stock twice
- Duplicate a Sale
- Duplicate a payment
- Duplicate a Return
- Duplicate a Delivery
- Duplicate an import
- Duplicate an adjustment

The Engine must support idempotent commits.

The Engine should identify previously processed operation IDs and return the existing result rather than applying the business effect again.

---

# Offline-First Requirements

BusinessOS must support offline:

- Product lookup
- Hardware scanning
- Phone-camera scanning where device support allows
- Manual barcode entry
- Purchase Orders
- Receiving Sessions
- Quick Add
- Reseller Lots
- Checkout Sessions
- Sales
- Returns
- Inventory Counts
- Inventory Adjustments
- Expenses
- Local audit history
- Backup creation

Offline records must use stable unique IDs.

A failed save should be recoverable.

Restarting the app must not duplicate a partially completed transaction.

Future synchronization must detect conflicts and must not silently overwrite records.

---

# Data Integrity and Validation

The Engine must validate business data before committing it.

Examples include:

- Quantity must be valid
- Accepted quantity cannot be negative
- Accepted quantity cannot exceed detected quantity without an explicit manual exception
- Damaged and accepted quantities must reconcile with detected quantity
- Sale quantity cannot exceed available quantity by default
- Return quantity cannot exceed eligible sold quantity
- Packaging conversion must be positive
- Barcode must be normalized
- Duplicate product mappings require review
- Monetary values must use appropriate precision
- Currency must be explicitly selected
- Session state transitions must be valid

Invalid operations must return clear explanations.

---

# Loss Prevention and Exceptions

BusinessOS should detect and surface:

- Short deliveries
- Excess deliveries
- Damaged goods
- Expired goods
- Rejected delivery items
- Unknown products
- Ambiguous barcode matches
- Duplicate barcode mappings
- Products sold below cost
- Unusually large discounts
- Negative inventory attempts
- Duplicate scans
- Duplicate commits
- Payment failures
- Unrecorded or abandoned carts
- Inventory-count differences
- Returns awaiting inspection
- Outstanding Purchase Order quantities
- Sealed products awaiting verification
- Cash-versus-sales differences later
- Old app versions later
- Backup not created recently later

The dashboard should eventually include an Exception Center rather than forcing owners to search for problems.

---

# Exception Center

The Exception Center should answer:

- What is wrong?
- How much business value may be affected?
- What caused the issue?
- What workflow created it?
- What action is required?
- Who resolved it later?
- When was it resolved?

Exception statuses may include:

- Open
- Acknowledged
- Investigating
- Resolved
- Dismissed with reason

Example exceptions:

- Delivery is short by 2 units
- Four items were received damaged
- Product was sold below cost
- Inventory count differs by 3
- Return is awaiting inspection
- Payment failed but cart remains open
- Barcode matches multiple products
- Unknown product was scanned
- Purchase Order remains partially delivered

---

# Backup and Restore

Before broad public release, Community Edition should provide:

- Export backup
- Import backup
- Restore preview
- Backup validation
- Backup version
- Export timestamp
- Record counts
- Duplicate-restore protection
- Clear local-storage warning
- Documented restore result
- Error handling
- Safe cancellation

Restoring a backup must not duplicate already existing Events or Transactions.

Cloud backup may come later.

BusinessOS must clearly explain that local browser or device data can be lost if the browser storage is cleared, the app is uninstalled, or the device fails without a backup.

---

# Privacy Requirements

Business records remain local by default in Community Edition.

BusinessOS Labs analytics must not collect:

- Product names
- Barcodes
- Inventory quantities
- Sales values
- Profit values
- Expenses
- Customer information
- Supplier information
- Business name
- Owner name
- Phone number
- Email address
- Address
- Actual item photos
- Purchase Order contents

Permitted anonymous analytics may include:

- Random installation ID
- App version
- First install date
- Last active date
- Device type
- Optional country or region
- Anonymous feature events
- Anonymous session events
- Error category without business data

Analytics must respect the user’s privacy setting.

---

# Future AI Capabilities

Future AI features may assist with:

- Invoice extraction
- Receipt extraction
- Product recognition
- Catalog-match suggestions
- Duplicate-product detection
- Barcode mapping suggestions
- Packaging-rule suggestions
- Pricing recommendations
- Low-stock forecasting
- Demand forecasting
- Inventory anomaly detection
- Supplier discrepancy detection
- Expense categorization
- Reseller-lot cost allocation
- Image-based product search
- Executive business summaries

AI output must be treated as suggested information unless the user confirms it.

AI must not silently commit inventory, sales, expenses, returns, or financial adjustments.

---

# Community Edition Scope

Community Edition should provide a strong, safe core experience.

Initial Community Edition targets include:

- Product records
- Barcode mapping
- Packaging rules
- Purchase Orders
- Expected stock
- Receive Delivery
- Quick Add
- Reseller Lot
- Phone-camera scanning
- HID hardware-scanner support
- Scanner testing
- Receiving reconciliation
- Inventory Transactions
- Quick Sale
- Barcode Checkout
- Returns
- Inventory Adjustments
- Inventory Counts
- Expenses
- Audit timeline
- Backup and restore
- Privacy controls
- Anonymous analytics
- Exception Center foundation

Future updates may include:

- Spreadsheet import
- AI invoice import
- Advanced catalog providers
- External POS integrations
- Payment-provider integrations
- Cloud synchronization
- Team members
- Permissions
- Branches
- Transfers
- Customer management
- Supplier portal
- Advanced forecasting
- Remote backups

---

# Engine Module Direction

The BusinessOS Engine may eventually contain modules such as:

- `business_event_engine.dart`
- `product_engine.dart`
- `catalog_engine.dart`
- `barcode_engine.dart`
- `packaging_engine.dart`
- `scanner_engine.dart`
- `purchase_order_engine.dart`
- `receiving_engine.dart`
- `inventory_engine.dart`
- `checkout_engine.dart`
- `payment_engine.dart`
- `sales_engine.dart`
- `returns_engine.dart`
- `inventory_count_engine.dart`
- `adjustment_engine.dart`
- `expense_engine.dart`
- `exception_engine.dart`
- `backup_engine.dart`
- `reporting_engine.dart`

Screens and widgets must call the Engine rather than implementing business rules independently.

---

# Initial Coding Order

1. Business Event model and status rules
2. Catalog Product model
3. Stock Item model
4. Barcode Mapping model
5. Packaging Rule model
6. Inventory Transaction model
7. Inventory Engine
8. Product and Barcode Engine
9. Purchase Order model and Engine
10. Expected-stock calculations
11. Receiving Session model and Engine
12. Receiving reconciliation
13. Quick Add through the Receiving Engine
14. Reseller Lot workflow
15. Shared Scanner Engine
16. Manual barcode entry
17. HID hardware-scanner support
18. Phone-camera scanning
19. Barcode receiving
20. Checkout Session model and Engine
21. Quick Sale through the Checkout Engine
22. Barcode Checkout
23. Payment and sale-completion rules
24. Returns
25. Inventory Adjustments
26. Inventory Count Sessions
27. Backup and restore
28. Exception Center
29. Reports and audit timeline
30. Spreadsheet import later
31. AI invoice import later

---

# Implementation Rule

Before implementing each module:

1. Define the real business workflow.
2. Define valid states.
3. Define invalid states.
4. Define required data.
5. Define resulting Business Events.
6. Define resulting Inventory Transactions.
7. Define failure and retry behavior.
8. Define offline behavior.
9. Define reversal and correction behavior.
10. Write Engine tests.
11. Build the user interface last.

No screen should directly modify permanent inventory quantities.

No screen should independently calculate authoritative business totals.

Every permanent business effect must pass through the BusinessOS Engine.

---

# Specification Freeze Rule

When this specification becomes version 1.0 Frozen:

- Clarifications are allowed.
- Safety corrections are allowed.
- Implementation details may be refined without changing business meaning.
- New ideas should be added to a Future Enhancements section.
- Core workflow changes require deliberate architecture review.
- The Engine must not be changed casually after dependent workflows are implemented.

The purpose of freezing the specification is to provide a stable foundation while BusinessOS Inventory is built.
