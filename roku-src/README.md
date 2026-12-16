# Cable for Roku 2.1 (SceneGraph)

Source for `roku-app/cable-roku-2.1.zip` (also `roku-app/cable-roku.zip`). Sideload the zip at http://<roku-ip> (Developer Mode).

- Feeds: `feed_base` in `manifest` (https://chasebdillard-ai.github.io/cable/roku/v2/): `guide.json`, `ch/<id>.json`, `od/index.json`, `od/<f>`.
- Perks list: `perks_url` (perks.json), same cyrb53 check as perks.js (`components/Util.brs`, verified against the JS).
- Profile import: sync.js code relay (ntfy.sh, AES-256-GCM read as CTR) in `components/SyncTask.brs`.
- `tools/check.py`: XML parse + BrightScript block balance + script uris + undefined calls/callbacks.
- `tools/make_assets.py [logo.png]`: header logo, splash and icons (default logo: ../cable-logo-modern.png).
- `tools/build.sh`: check, then zip (files at the zip root) into ../roku-app/.
- Fonts: Nunito (SIL OFL, fonts/OFL-Nunito.txt), static 500/800 instances of the repo's variable woff2.
