# Vegham Shop Owner Portal — test checklist

Run after configuring the same Supabase project as the Admin Panel. Use disposable test accounts and products.

| # | Test | Expected |
|---|---|---|
| 1 | Flutter setup, analyzer, unit tests | Project resolves and tests pass; fix any SDK/version-specific warnings before submission. |
| 2 | App without public key | A setup instruction appears; no secret key is required. |
| 3 | New owner signup | Auth user and shop_owner profile created by existing trigger; confirm email if enabled. |
| 4 | Log in / restart app | Owner session persists, invalid password shows error, logout returns to welcome. |
| 5 | Admin credentials in owner app | Access blocked; no owner screen. |
| 6 | Registration categories & zones | Real active lookups loaded from backend; no hardcoded IDs or names. |
| 7 | Missing registration values | Inline validation; submit blocked. |
| 8 | Camera/gallery and large/invalid file | Valid JPG/PNG/WebP preview, invalid/over 5 MB file rejected. |
| 9 | GPS disabled/denied/permanently denied | Helpful message; no false coordinate; permission can be granted in settings then retried. |
| 10 | Submit registration | New shop in Admin Panel, pending and inactive; photo path owner/shop scoped; GPS saved. |
| 11 | Pending owner | Approval timeline, product management inaccessible. |
| 12 | Approve only | App displays awaiting activation (Realtime or Refresh Status). |
| 13 | Activate shop | Home opens, real catalogue counts appear. |
| 14 | Add product | Photo stored in private product-images bucket; product appears in app and Admin Panel. |
| 15 | Invalid product fields | Invalid price, offer above price, negative quantity, too many decimals, missing photo/unit/category rejected. |
| 16 | Edit product fields / image | Same product row updated; new image signed URL shown. No duplicate row. |
| 17 | Availability toggle / zero quantity | In-stock status and product totals update; toggle on with 0 quantity is rejected; saving qty 0 marks unavailable. |
| 18 | Search, status and category filters | Correct filtered catalogue, clear filters and empty state. |
| 19 | Delete confirmation | Cancel leaves row unchanged. Confirm deletes only if existing owner DELETE RLS permits. Refresh validates row is gone in admin. |
| 20 | Realtime change from Admin Panel | Mobile catches shop/product change, manual refresh recovers if Realtime unavailable. |
| 21 | Deactivate active shop | Owner is blocked from catalogue editing, including an open editor. Test reactivation. |
| 22 | Rejected registration | Rejected status shown and product management blocked. |
| 23 | Sign in as a second owner | Owner can see their own registration and products only. |
| 24 | Direct RLS tests as second owner | Attempt select/update/delete of first owner's shop/products, and unauthorized image access; must deny/return no row. Test database policies, not just UI. |
| 25 | Owner attempts approval/admin role modification | Database must reject changes, independent of UI. |
| 26 | Poor network / expired signed image | User can refresh/retry, failed write reports error, no duplicate products after refresh. |
| 27 | Android release / iOS device | Camera/gallery and foreground GPS work; no runtime overflow on small screens. |

## Read-only database checks if a backend denial occurs

Run in Supabase SQL Editor as the project administrator (inspection only):

```sql
select schemaname, tablename, policyname, cmd, roles, qual, with_check
from pg_policies
where (schemaname = 'public'
       and tablename in ('profiles', 'shops', 'products', 'shop_categories',
                         'product_categories', 'delivery_zones'))
   or (schemaname = 'storage' and tablename = 'objects')
order by schemaname, tablename, policyname;

select schemaname, tablename
from pg_publication_tables
where pubname = 'supabase_realtime'
  and tablename in ('shops','products');

select id, public, file_size_limit, allowed_mime_types
from storage.buckets
where id in ('shop-images', 'product-images');
```

The SQL Editor's administrator privileges are not an owner RLS test. Test access using separate authenticated owner sessions. Do not disable RLS as a workaround.

## Known pending work

- Actual Flutter build, analyzer and unit-test execution.
- Supabase Auth owner signup + trigger, email verification, private image uploads.
- Product delete RLS, cross-owner policy tests, Realtime publication verification.
- Physical Android/iOS GPS and photo testing.
