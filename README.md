# GCRA Trail Reporting

Mobile-first public trail hazard form and a private management map.

## Step 1: Supabase
1. Open your Supabase project, then SQL Editor > New query. Paste and run all of schema.sql ONCE (designed for your new, empty project).
2. Go to Authentication > Users, add an email/password user for each manager. Use a strong, unique password and confirm the email.
3. Return to SQL Editor to add each manager to the allowlist, replacing the example email:
   ```sql
   insert into trail_private.admins (user_id)
   select id from auth.users where email = 'manager@example.com'
   on conflict do nothing;
   ```
4. Disable public signups in Authentication settings. Riders do not need an account.

## Step 2: GitHub Pages
1. Extract this ZIP. Upload the files inside it to the root of your GitHub repository (Add file > Upload files). Commit changes. Do not upload the ZIP itself.
2. Go to repo Settings > Pages. Select Deploy from a branch > main > /(root) > Save.
3. Once published, open the GitHub Pages URL. The public reporting form is the home page. Add /admin.html to the URL to access the private management map.
4. Submit a test report and verify it appears in the manager dashboard. Try an anonymous read/update and unauthorized login; only allowlisted accounts should have access to reports or photos.

## Important limitations
This is a prototype, not ready for unrestricted public release. Anonymous inserts and private photo upload have database constraints, a short upload window and a honeypot, but not robust server-side CAPTCHA or rate limiting. Before distributing the link, add server-side abuse prevention and verify database permissions and photo access in the live project. Photo formats must be decodable by the browser; uploaded copies are converted to JPEG without original metadata. No offline submission. Free plan limits and inactivity pausing apply. Photos are private, and a manager uses short-lived signed URLs. No public map of reports is provided.

## Trail GIS data
Replace trails.geojson with WGS 84 (EPSG:4326) GeoJSON of the actual trails (LineString/MultiLineString, a name property for each). The form fits the layer automatically once provided; no actual trail geometry is included. The placeholder map starts at a general Michigan extent. All four supplied categories are included with washout and downed tree first.
