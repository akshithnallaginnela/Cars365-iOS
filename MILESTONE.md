# iOS parity milestone

This checklist measures **20 customer feature groups** from the Android app. A group counts as complete when its iOS flow is implemented and both the simulator and unsigned iPhone targets pass macOS CI. It does **not** mean the flow has been tested on a physical iPhone. Feature groups are counted equally; this is a scope measure, not a time or effort estimate.

| # | Feature group | Status |
|---|---|---|
| 1 | Five-tab shell and native navigation | Complete |
| 2 | Home and featured inventory | Complete |
| 3 | Buy inventory, search, filters and paging | Complete |
| 4 | Car detail, gallery and specifications | Complete |
| 5 | Phone OTP sign-in and persistent session | Complete |
| 6 | Saved cars | Complete |
| 7 | Car enquiry submission | Complete |
| 8 | Profile edit, sign-out and account deletion request | Complete |
| 9 | Basic sell request submission | Complete |
| 10 | Consented loan callback submission | Complete |
| 11 | My enquiries and sell/loan request history | Complete |
| 12 | Sell photos and video upload | Pending |
| 13 | Sell draft recovery and edits | Pending |
| 14 | Loan consent withdrawal | Pending |
| 15 | Auction browse and detail | Pending |
| 16 | Auction booking and payment | Pending |
| 17 | Customer documents | Pending |
| 18 | Notifications and preferences | Pending |
| 19 | Telugu/Hindi localization | Pending |
| 20 | About, FAQ and support content | Pending |

**Verified scope: 11/20 = 55%.** All 11 groups passed the macOS simulator build and unsigned iPhone compile in [CI run 48746601752](https://github.com/akshithnallaginnela/Cars365-iOS/actions/runs/48746601752). Physical iPhone testing remains 0/20 because the device has not arrived and Apple Developer enrollment is pending.
