# Native SwiftUI app on hosted Supabase, installed from Xcode

The app is native SwiftUI (iOS 17+) talking directly to a hosted Supabase project (Postgres, Auth with Google sign-in, Storage for photos). There is no custom server and no local database. The course allowed React Native or Flutter, but native gives the simplest local notifications and uses the platform already known. "Hosted" is met by the Supabase backend. The app is distributed by installing it from Xcode onto a personal iPhone rather than through TestFlight or the App Store, which avoids the paid developer program. Free-account installs expire after 7 days, so reinstall before any demo.

## Consequences

- All tables share one schema across users. Isolation comes from Postgres row-level security (`owner_id = auth.uid()`), not separate databases.
- Graders can't install the app from a link. The README documents build steps and env placeholders instead.
