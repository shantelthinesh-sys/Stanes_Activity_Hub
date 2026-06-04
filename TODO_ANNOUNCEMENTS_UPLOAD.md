# TODO — Upload Announcement (Admin + Student) 

## Step 1 — Admin upload entry point
- [x] Locate admin events area (admin UI is in `lib/screens/dashboards/admin_dashboard.dart`)
- [ ] Add prominent “Upload Announcement” button to Admin Events tab
- [ ] Add file_picker dependency + wire file selection
- [ ] Implement student routing + fix view/download buttons


## Step 2 — Upload form UI
- [x] Created `lib/screens/announcements/admin_upload_announcement_screen.dart`
- [ ] Ensure file picker works for PDF/JPG/JPEG/PNG

## Step 3 — Dependencies for file picker
- [ ] Add `file_picker` to `pubspec.yaml`
- [ ] Update upload screen to use `file_picker`

## Step 4 — Backend wiring
- [x] Uses `AnnouncementsService.uploadAndCreateAnnouncement()`
- [ ] Ensure service has delete/update/fetch-all for admin management (optional per your requirement)

## Step 5 — Student display + integration
- [ ] Student routing: Sports/Events/Exams/Academics/General to announcements feeds
- [ ] Student card buttons: View PDF + Download must actually open/download URL (no prints)

## Step 6 — Verification checklist
- [ ] Admin can upload file
- [ ] File stored in Supabase storage bucket `announcements`
- [ ] Metadata saved in `announcements` table
- [ ] Students see announcements in correct category page

