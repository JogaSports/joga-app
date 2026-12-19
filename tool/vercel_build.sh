#!/usr/bin/env bash
# Vercel build (vercel.json runs this; Vercel caps the build command at 256
# characters, so the details live here).
#
# Settings come from the Vercel project's Environment Variables. With none
# set (the demo site) the app builds on fake data. The staging site sets
# USE_FAKE=false, SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY and ENV_LABEL.
set -euo pipefail

flutter/bin/flutter pub get
flutter/bin/flutter build web --release \
  --dart-define=USE_FAKE="${USE_FAKE:-true}" \
  --dart-define=SUPABASE_URL="${SUPABASE_URL:-}" \
  --dart-define=SUPABASE_PUBLISHABLE_KEY="${SUPABASE_PUBLISHABLE_KEY:-}" \
  --dart-define=ENV_LABEL="${ENV_LABEL:-STAGING}"

# Link previews need the site's full address. Vercel provides the
# production domain (the custom domain once one is added, e.g.
# demo.jogasports.co.uk). Locally it falls back to the demo address.
SITE_URL="https://${VERCEL_PROJECT_PRODUCTION_URL:-joga-app.vercel.app}"
sed -i "s#__SITE_URL__#${SITE_URL}#g" build/web/index.html

# The staging site: say so in previews, and keep it out of search results.
if [ "${USE_FAKE:-true}" = "false" ]; then
  sed -i 's#Joga Sports · Interactive demo#Joga Sports · Staging#g' build/web/index.html
  sed -i 's#<meta charset="UTF-8">#<meta charset="UTF-8">\n  <meta name="robots" content="noindex">#' build/web/index.html
fi
