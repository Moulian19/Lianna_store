# invoice_store

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Testimonial image uploads

Testimonial screenshots are selected from the device and uploaded to Supabase
Storage. The public storefront reads the image list from the Supabase
`testimonials` table.

1. Create a Supabase project and a public Storage bucket named `testimonials`.
   Set the bucket's maximum file size to 5 MB and allowed MIME types to
   `image/jpeg`, `image/png`, and `image/webp`.
2. In the Supabase SQL Editor, run:

   ```sql
   create table public.testimonials (
     id uuid primary key default gen_random_uuid(),
     image_path text not null,
     created_at timestamptz not null default now()
   );

   alter table public.testimonials enable row level security;

   create policy "Public can read testimonials"
     on public.testimonials for select using (true);
   create policy "Admins can add testimonials"
     on public.testimonials for insert to authenticated with check (true);
   create policy "Admins can delete testimonials"
     on public.testimonials for delete to authenticated using (true);

   create policy "Public can read testimonial images"
     on storage.objects for select using (bucket_id = 'testimonials');
   create policy "Admins can upload testimonial images"
     on storage.objects for insert to authenticated
     with check (bucket_id = 'testimonials');
   create policy "Admins can delete testimonial images"
     on storage.objects for delete to authenticated
     using (bucket_id = 'testimonials');
   ```

3. Disable public sign-ups in Supabase Authentication and create an admin user
   from the Supabase dashboard. Use this account to sign in to the admin app;
   the Testimoni page reuses the same session, so it does not ask for a second
   Supabase login. Accounts previously created through the old MockAPI login
   are not migrated and must be created in Supabase Auth. For local Flutter Web
   testing, run the admin app on port 3000:

   ```powershell
   flutter run -t lib/main_admin.dart -d chrome --web-port=3000
   ```

   In Supabase Authentication > URL Configuration, set the Site URL to
   `http://localhost:3000` and allow that URL in Redirect URLs. The admin
   login's password-reset link returns to the app; open the Testimoni page to
   enter and save the new password. Use the deployed website URL instead of
   localhost for a production deployment.
4. The current project URL and publishable key are configured as defaults in
   `lib/backend/services/supabase_config.dart`, so both entry points can be launched
   without extra flags. To use a different Supabase project, get its Project
   URL and publishable key from Project Settings and override the defaults:

   ```powershell
   flutter run -t lib/main_admin.dart `
     --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co `
     --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY

   flutter run -t lib/main.dart `
     --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co `
     --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
   ```

   Use the same `--dart-define` values when building the admin and storefront
   releases. Never put a Supabase `service_role` key in the Flutter app.
