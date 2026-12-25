# ERPNext Module Blueprint → Cloud Firestore Mapping

Your local ERPNext (`v16.64.1` at `http://localhost:8080`) is used as the **reference design** for proven business modules — ported cleanly into Firebase Firestore so your laptop does **not** need to stay on 24/7.

| ERPNext DocType / Module | Cloud Firestore Collection | Flutter Model | Key Pattern Borrowed |
| :--- | :--- | :--- | :--- |
| `Item` | `products` | `VisorProduct` | SKU, unit (`pcs`), reorder threshold (`lowStockThreshold`), stock snapshot |
| `Item Price` / `Pricing Rule` | `customer_rates/{customerId}` | `Map<String, double>` | Customer-specific negotiated selling rates auto-filled on bills & orders |
| `Sales Order` | `orders` | `FactoryOrder` | Sequential ID (`ORD-101`), line items snapshot, status workflow (`new` → `dispatched`) |
| `Sales Invoice` | `invoices` | `InvoiceBill` | Numbering series (`INV-2026-0201`), customer snapshot, previous due + current total |
| `GL Entry` / `Payment Entry` | `ledger_entries` | `LedgerEntry` | Append-only debit/credit khata supporting partial payments & multi-month dues for both customers and labor |
| `Job Card` / `Timesheet` | `work_entries` | `WorkEntry` | Stage logging (`Cutting`, `Molding`, `Coating`, `Assembly`, `Packing`), qty, rejected qty, approval lock |
| `Stock Ledger Entry` | `inventory_movements` | *(Phase 4)* | Raw material in/out ledger |
| `Role Permissions Manager` | `firestore.rules` | `UserRole` | Strict server-enforced isolation between `owner`, `labor`, and `customer` |
