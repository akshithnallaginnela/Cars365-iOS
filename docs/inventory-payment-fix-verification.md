# Inventory and auction fixes — 15 December 2026

Implemented in the iOS workspace:

- Car value equality now includes content, so status and image changes for the same car ID are observable as changed values. Both tabs use the shared refreshed inventory; fresh detail responses also update that inventory.
- Inventory starts loading during the splash and refreshes on Home/Buy tab changes and foreground entry. Concurrent refresh callers share a request that survives view cancellation. Transient GET failures retry automatically; payment writes never automatically retry.
- Inventory reads bypass stale local responses. Revision changes restart pagination, and responses from an older page request cannot append to a newer refresh. Staging and production disk snapshots use separate filenames.
- A missing/blank image URL shows a placeholder. Remote photo state resets with the URL, and the featured Home card resets with its car ID. The staging Home fallback that displayed a sold car as featured inventory was removed.
- Auction Pay uses a prominent bottom control with validation/loading/error feedback. Expired auctions explain why payment is disabled. Payment status checking appears only when there is a pending checkout.
- Warranty shield removed in the existing image asset. See [artwork edit and exact prompt](warranty-artwork-edit.md).

Checks completed:

- Payment contract checks: passed with the installed Swift compiler, including expired/upcoming/booked/invalid schedules, fee/GST totals, currency and test/live key isolation.
- Inventory regression checks: passed for automatic retry, shared refresh cancellation, same-ID status/photo updates, blank photo URLs, cursor revision restart, stale pagination responses and preventing automatic payment-write replay. The initial Windows run used an ignored `build/CombineTestShim.swift` for the store's Combine wrappers; this verifies state/network logic, not native observation or rendering. The subsequent macOS build passed the checks with actual Combine.
- Staging configuration checks: passed.
- Swift source syntax and `git diff --check`: passed.
- PNG inspection: genuine alpha transparency, including the former shield region.

Staging investigation:

- Public car API returned the new image-free listing with `images: []`; it did not assign another car's image.
- The latest staging auction ended at 11:42 AM IST on 15 December 2026, explaining its disabled payment control by that time. No auction times or data were changed.
- The staging Worker has both Razorpay test secret names and the expected booking fee/GST database columns.
- Both previously saved staging test key pairs returned HTTP 401, `Authentication failed`, from a read-only Razorpay orders request, including the recheck at 11:54 AM IST after the user enabled dashboard Test mode.
- The replacement test key pair supplied afterward passed authentication with HTTP 200. Both test secrets were updated together on `markandeya-car-bazar-api-staging` through the project-local Wrangler CLI. The matching test entries in the existing ignored `.dev.vars` and `.env` files were updated without changing other entries. No secret values were written to tracked files or command arguments.
- Confirmed the new secret deployment at 100%: version `ec803ea1-c365-4ab5-af6a-86c9157a1410`. No backend source code was deployed.
- Created and fetched unpaid Razorpay test order `order_UCE8Mz3eIKfzIm` using the auction handler's order request: INR 118,000 paise (Rs 1,180), status `created`, amount paid zero. This verifies provider order creation, not a captured payment or the complete authenticated mobile booking flow. No test car/customer records were created. The previous staging auction has expired, so a fresh active auction is needed for the device checkout check.

No production deployment, production secret change or database write was performed. The test secret was supplied in chat; rotate it after testing and sync the replacement through the same staging secret workflow.

Connected iPhone installation:

- Built the fixes as staging build **9** on the separate private branch `ios/iphone-fixes-2026-12-15`, commit `e9976fb2c3506d3c4ff7bfa90cedb1dcd5dd8de7`. The original working branch and real staging index were preserved; the unrelated staged `shared/build.gradle.kts` change was excluded from the build commit.
- [macOS staging build 49482188855](https://github.com/akshithnallaginnela/Cars365-iOS/actions/runs/49482188855) passed configuration, payment and inventory regressions, Xcode device compilation, and IPA packaging.
- Downloaded `build/iphone-build-9/build/Cars365-Staging-unsigned.ipa`; SHA-256 `455638DCDD3A4504AEDAFA34399EDF9202C91F1DA9408C5A2FDDC14E21A2824C`.
- Signed and installed through the existing Sideloadly setup. Read the installed app metadata directly through the connected iPhone's installation service and confirmed **CARS 365 Test build 9**, replacing build 8 under the same signed bundle ID. Sideloadly's installation record reports build 9, no error and zero failures.
- Native compilation and installation are verified. On-device layout/interaction and a completed payment still need verification; a fresh active staging auction is required because the earlier auction expired.
