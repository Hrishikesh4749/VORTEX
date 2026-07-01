# VORTEX

A Flutter app for student document verification. Students upload their Aadhaar, Voter ID, and marksheets; on-device OCR extracts the text; an admin reviews, verifies, or rejects each submission. The whole pipeline runs on Firebase with no third-party verification APIs.

---

## What it does

Students sign up, fill in their details, then submit up to four documents one at a time. For each document, the app:

1. Checks image sharpness before running OCR — blurry photos get a warning before wasting the student's time
2. Runs Google ML Kit text recognition on-device
3. Compares the OCR output against the values the student entered (Aadhaar number, name, DOB, etc.)
4. Auto-verifies if all essential fields match; otherwise marks it Pending for admin review

Admins get a dashboard showing every student's submission status. They can open any document, see the actual uploaded image with colour-coded OCR bounding-box highlights, verify or reject with a reason, and browse a student's full upload history across re-submissions.

---

## The two sides

**Student**
- Sign up / sign in with email and password
- Fill out a one-time details form (name, phone, email)
- Upload four documents: Aadhaar Card, Voter ID, 10th Marksheet, 12th Marksheet
- Get notified when a document is verified or rejected
- Re-upload rejected documents directly from the notification
- View upload history and current status on the dashboard
- Edit name and phone number from the Profile screen

**Admin**
- Separate login via `@admin.vortexapp.com` email domain
- Dashboard showing all students and their per-document submission status
- Tap any document card to open a popup with three tabs:
  - **Document** — zoomable image with OCR highlights (green = matched, amber = partial, grey = unmatched)
  - **Details** — verified field values + duplicate detection result
  - **History** — every previous upload with thumbnail, date, similarity score, and quality label
- Quality warning badge on cards where the image was flagged as blurry
- Document Management, Reports, Notifications, Trash all accessible from the menu
- Inline document thumbnails on submission cards (no need to open popup just to see what was uploaded)

---

## Verification pipeline

Each document goes through this chain on the student's device:

```
Pick image
  → Sharpness check (Laplacian variance, pure Dart)
  → ML Kit OCR (on-device, no internet required)
  → Field comparison (Aadhaar uses Verhoeff checksum, Voter ID matches 6 regional formats)
  → Auto-verify or mark Pending
  → Upload image to Firebase Storage
  → Save metadata + SHA-256 document hash to Firestore
```

On the admin side, when a submission is opened:

```
Popup opens
  → Load upload history from Firestore (all previous versions)
  → Run duplicate check: collectionGroup query on aadharHash / voterId / hallTicket
  → Show result in Details tab (green = unique, red = same number found on another student)
```

Nothing in this pipeline calls a paid API. OCR is Google ML Kit (on-device). Hashing uses SHA-256 from the `crypto` package (Dart, MIT licensed). Duplicate detection is a Firestore `get()`.

---

## Project structure

```
lib/
├── main.dart
├── components/
│   └── auth_ui.dart               shared auth layout
├── screens/
│   ├── auth/                      sign in, sign up, forgot password
│   ├── student/
│   │   ├── dashboard/             home tab + content
│   │   ├── forms/                 Aadhaar, Voter ID, 10th, 12th forms
│   │   ├── upload_document_screen.dart   OCR + comparison + upload
│   │   ├── notification_screen.dart
│   │   ├── profile_screen.dart
│   │   ├── trash_screen.dart
│   │   ├── reupload_screen.dart
│   │   ├── help_screen.dart
│   │   └── faq_screen.dart
│   └── admin/
│       ├── admin_dashboard_screen.dart   main admin view
│       ├── submission_popup.dart         3-tab document review popup
│       ├── admin_document_preview.dart   zoomable image + OCR overlay
│       ├── document_management_screen.dart
│       ├── report_generation_screen.dart
│       ├── admin_notifications_screen.dart
│       ├── admin_trash_screen.dart
│       └── settings_screen.dart
├── services/
│   ├── storage_service.dart       Firebase Storage upload
│   └── student_service.dart
├── utils/
│   ├── document_validators.dart   Verhoeff, Voter ID patterns, sharpness
│   ├── app_constants.dart
│   ├── theme.dart
│   ├── validators.dart
│   └── profile_image_notifier.dart
└── widgets/
    ├── splash_screen.dart
    └── profile_image_widget.dart
```

---

## Getting started

**Prerequisites:** Flutter 3.x, Dart 3.x, a Firebase project with Firestore + Storage + Auth enabled.

```bash
# 1. Clone and install
git clone https://github.com/k-vaidoorya/Vortex-app.git
cd Vortex-app
flutter pub get

# 2. Connect Firebase (if not already done)
# Add google-services.json to android/app/
# Run: flutterfire configure

# 3. Deploy security rules (required — the app won't work without these)
firebase deploy --only firestore:rules --project fire-setup-33812
firebase deploy --only firestore:indexes --project fire-setup-33812
firebase deploy --only storage --project fire-setup-33812

# 4. Run
flutter run
```

> The storage rules deployment in step 3 is the most critical one. Without it, Firebase Storage rejects all uploads and the admin can't see any documents.

---

## Environment

| Target | Status |
|--------|--------|
| Android | ✅ fully supported |
| Web | ⚠ OCR doesn't work on web (ML Kit is Android/iOS only) |
| iOS | ⚠ Firebase iOS config not included — needs provisioning |
| Windows | ✅ Firebase config present |

---

## Key dependencies

| Package | Purpose |
|---------|---------|
| `google_mlkit_text_recognition` | On-device OCR — no API key, free |
| `firebase_auth` | Authentication |
| `cloud_firestore` | Document storage and queries |
| `firebase_storage` | Image/PDF storage |
| `crypto` | SHA-256 hashing for duplicate detection |
| `image_picker` / `file_picker` | Document selection |
| `shared_preferences` | Local profile image path caching |
| `intl_phone_field` | Phone number input with country code |
| `intl` | Date formatting |

Full list in [`pubspec.yaml`](pubspec.yaml).

---

## Notes

- Admin role is determined by email domain (`@admin.vortexapp.com`). The Firestore rules enforce this server-side so it can't be spoofed after signup.
- The `locked` flag that prevents re-uploads after verification is enforced in Firestore rules — a student's client cannot set `locked: true` on their own documents.
- Notifications auto-expire: 30 days in the inbox, then move to trash. 15 days in trash, then permanently deleted.
- The duplicate detection uses a SHA-256 hash of the Aadhaar number — the plaintext is never stored in Firestore.

---

For questions, open an issue or contact [@k-vaidoorya](https://github.com/k-vaidoorya).
