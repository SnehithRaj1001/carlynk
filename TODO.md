# Autonova - C2C Car Selling Platform TODO

## Phase 1: Setup, Architecture & Data Modeling
- [x] Add Dependencies (`firebase_auth`, `cloud_firestore`, `firebase_storage`, `firebase_messaging`, `image_picker`, `flutter_map`, `latlong2`, `geolocator`, `flutter_riverpod`, `shared_preferences`)
- [x] Set up State Management (Riverpod) & App Architecture
- [x] Define Core Data Models
  - [x] `UserModel` (id, name, email, phone, profilePicture, rating, favorites, fcmToken)
  - [x] `CarListingModel` (id, sellerId, make, model, year, price, mileage, description, features, images, status, location_lat, location_lng, isPremium, createdAt)
  - [x] `Chat/MessageModel` (id, senderId, receiverId, listingId, text, isRead, timestamp)

## Phase 2: Advanced Authentication
- [x] Auth landing screen with entry buttons
- [x] Create UI for Login & Registration
- [x] Implement Email/Password Auth
- [x] Implement Social Login (Google Sign-In)

## Phase 3: Seller Flow (Adding Cars)
- [x] Create Multi-step "Add Listing" Wizard
- [x] Map Integration: Pinpoint car location or auto-detect via GPS (requests permission + settings)
- [x] Image Uploads (Cloudinary + camera)
- [x] Photo UX: full-screen preview + remove all
- [x] Optional API Integration: VIN Decoder to auto-fill car specs
- [x] Save listing to Cloud Firestore
- [x] Integrate Premium Listing option
- [x] Map picker: pin always centered on selection
- [x] Add Listing: location permission prompt and fallback
- [x] Add Listing: tap photo for full-screen preview (single image)

## Phase 4: Buyer Flow (Browsing & Searching)
- [x] Home Screen: Featured/Premium listings, recently added, nearby cars
- [x] Map View: Marker clustering, user location tracking, and 'Locate Me' button
- [x] Advanced Search & Filter: Price/year ranges, make/model, and distance slider
- [x] Real-time Distance tracking & accurate location-based logic
- [x] Car Details Screen: Image carousel, full specs, seller rating, and map location
- [x] "Favorite/Save" car functionality

## Phase 5: Communication & Notifications
- [x] Chat UI for real-time messaging with read receipts
- [x] Inbox Screen with unread badges
- [x] Listing-based Chat architecture (Buyer/Seller/Listing)
- [x] Push Notifications (Firebase Cloud Messaging) - Initial Setup
- [x] Loading states (Shimmer effects)
- [x] App Icon & Splash Screen
