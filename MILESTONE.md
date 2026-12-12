# iOS parity milestone

This checklist measures **20 customer feature groups** from the Android app. A group counts as complete when its iOS flow is implemented and both the simulator and unsigned iPhone targets pass macOS CI. It does **not** mean the flow has been tested on a physical iPhone. Feature groups are counted equally; this is a scope measure, not a time or effort estimate.

| # | Feature group | Status |
|---|---|---|
| 1 | Five-tab shell and native navigation | Implemented; compiled |
| 2 | Home and featured inventory | Implemented; compiled |
| 3 | Buy inventory, search, filters and paging | Implemented; compiled |
| 4 | Car detail, gallery and specifications | Implemented; compiled |
| 5 | Phone OTP sign-in and persistent session | Implemented; compiled |
| 6 | Saved cars | Implemented; compiled |
| 7 | Car enquiry submission | Implemented; compiled |
| 8 | Profile edit, sign-out and account deletion request | Implemented; compiled |
| 9 | Basic sell request submission | Implemented; compiled |
| 10 | Consented loan callback submission | Implemented; compiled |
| 11 | My enquiries and sell/loan request history | Implemented; compiled |
| 12 | Sell photos and video upload | Implemented; compiled |
| 13 | Sell draft recovery and edits | Implemented; compiled |
| 14 | Loan consent withdrawal | Implemented; compiled |
| 15 | Auction browse and detail | Implemented; compiled |
| 16 | Auction booking and payment | Implemented; compiled |
| 17 | Customer documents | Implemented; compiled |
| 18 | Notifications and preferences | Integration prepared; Firebase/APNs setup pending |
| 19 | Telugu/Hindi localization | Implemented; compiled |
| 20 | About, FAQ and support content | Implemented; compiled |

**Implemented and compiled scope: 19/20 = 95%.** Simulator and unsigned Release iPhone compilation passed for source `26a33f1` in [native CI run 49010510521](https://github.com/akshithnallaginnela/Cars365-iOS/actions/runs/49010510521). The run also checks payment price/GST/environment rules, translation-file syntax, simulator launch, and public navigation; see the run for each result. This percentage measures feature groups, not runtime correctness or App Store readiness.

The branch also fills earlier gaps in first-sign-in profile completion, car filters/specifications/inspection fields, engine video, share/contact actions, dealer content and service flags, offline inventory, notification tap routing, and consented location. Location collection was explicitly approved by the owner on 12 December.

Physical iPhone testing remains **0/20**. Apple membership and Firebase iOS registration are not ready. Notifications cannot be completed until the iOS Firebase configuration and APNs key are provided and tested. The backend APNs change is deployed to staging as `a01c1689-9d6d-474e-9b9f-48c70b3085a2`; notification regression tests, Worker typecheck and staging API/database health checks passed. `backend-ios-push.patch` contains the isolated source change. Production rollout needs approval.

A green compile does not verify live OTP receipt, camera/microphone behavior, payment settlement, upload recovery, consent exports or push delivery. Those runtime checks and signing/store requirements are in [RELEASE_SETUP.md](RELEASE_SETUP.md). Full Android parity and release readiness are **not yet certified**.
