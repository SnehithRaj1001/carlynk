# Autonova - Luxury Car Marketplace Documentation

## 1. Project Overview & Context
**Autonova** is a premium, full-featured mobile application designed for buying and selling luxury vehicles. Built with Flutter, it provides a seamless, high-end experience for car enthusiasts and dealers. The app focuses on aesthetic excellence, real-time interactions, and a comprehensive listing management system.

### Core Objectives:
- Provide a secure marketplace for vehicle transactions.
- Enable real-time communication between buyers and sellers.
- Simplify the car listing process with automated data fetching (VIN decoding).
- Offer advanced search and filtering capabilities with map-based discovery.

---

## 2. Technical Stack
- **Framework:** Flutter (Dart)
- **State Management:** Flutter Riverpod (Functional & Reactive)
- **Backend:** Firebase (Authentication, Firestore, Storage, Cloud Messaging)
- **Media Hosting:** Cloudinary (High-performance image and video delivery)
- **Maps:** `flutter_map` with OpenStreetMap data.
- **Design System:** Custom Luxury UI (Glassmorphism, Vibrant Gradients, Smooth Animations)

---

## 3. App Flow
1.  **Authentication Gate:**
    - The app checks for an active session.
    - If unauthenticated: Redirects to **Login/Register** screens.
    - If authenticated: Boots to the **Main Navigation Screen**.
2.  **Discovery (Home & Search):**
    - Users land on the **Home Screen** featuring trending listings and categories.
    - **Search Screen** allows granular filtering by price, brand, year, and location.
    - **Map View** enables location-based browsing of nearby vehicles.
3.  **Engagement:**
    - Users can view **Car Details**, including media galleries, specifications, and seller info.
    - Real-time **Chat** allows direct negotiation within the app.
    - Users can **Review** sellers and mark listings as **Favorites**.
4.  **Selling (Listing Wizard):**
    - A multi-step **Add Listing Wizard** guides sellers through inputting vehicle details, uploading media via Cloudinary, and setting location.
5.  **Management (Profile & Settings):**
    - Users manage their own listings, view buying history, and receive notifications for messages or price drops.

---

## 4. File Structure & Descriptions

### Core Files
- `lib/main.dart`: Entry point of the application. Initializes Firebase, background notifications, and sets up the global design theme (Light/Dark).
- `lib/firebase_options.dart`: Auto-generated Firebase configuration for multi-platform support.

### `lib/config/`
- `cloudinary_config.dart`: Configuration constants for Cloudinary media uploads.

### `lib/models/`
- `car_listing_model.dart`: Data structure for vehicle listings, including price, specs, and status.
- `chat_room_model.dart`: Represents a conversation thread between two users.
- `message_model.dart`: Individual message data within a chat.
- `notification_model.dart`: Data structure for in-app and push notifications.
- `review_model.dart`: Ratings and feedback data.
- `user_model.dart`: Profile information for Autonova users.
- `listing_filter.dart`: Helper model for managing search filters.
- `question_model.dart`: (If applicable) Model for Q&A on listings.

### `lib/services/` (Business Logic & External APIs)
- `auth_service.dart`: Wraps FirebaseAuth for login, registration, and session management.
- `listing_service.dart`: Manages Firestore operations for creating, updating, and fetching car listings.
- `chat_service.dart`: Handles real-time message syncing and room creation.
- `cloudinary_service.dart`: Handles uploading images and videos to Cloudinary.
- `notification_service.dart`: Manages FCM (Firebase Cloud Messaging) and local notification triggers.
- `app_notification_service.dart`: Internal logic for processing and displaying notifications.
- `review_service.dart`: Handles the submission and retrieval of user reviews.
- `vin_service.dart`: Utilizes external APIs to decode Vehicle Identification Numbers (VIN) into vehicle specs.

### `lib/providers/` (State Management)
- `auth_providers.dart`: Exposes the current user's auth state.
- `listing_providers.dart`: Manages the state of listings (filtered, favorites, user-owned).
- `chat_providers.dart`: Stream providers for active chats and messages.
- `notification_providers.dart`: Manages notification counts and list state.
- `theme_providers.dart`: Controls the application's light/dark mode persistence.
- `review_providers.dart`: Provides state for reviews on specific listings or sellers.

### `lib/screens/` (UI Layer)
#### `auth/`
- `auth_gate.dart`: Routing logic to switch between auth and main app.
- `auth_screen.dart`: Entry UI for authentication choice.
- `login_screen.dart`: User login interface.
- `register_screen.dart`: New user account creation.

#### `home/`
- `home_screen.dart`: The primary dashboard with featured content.

#### `listings/`
- `add_listing_wizard.dart`: Multi-step form for creating new car listings.
- `car_details_screen.dart`: Comprehensive view of a single car listing.
- `search_listings_screen.dart`: Advanced search interface with filters.
- `map_listings_screen.dart`: Interactive map showing car locations.
- `favorite_listings_screen.dart`: User's saved/bookmarked cars.
- `my_listings_screen.dart`: (In listings folder) Shortcut to manage own posts.

#### `chat/`
- `inbox_screen.dart`: List of all active conversations.
- `chat_room_screen.dart`: Real-time messaging interface.

#### `profile/`
- `profile_screen.dart`: User profile overview and logout.
- `my_listings_screen.dart`: (In profile folder) Detailed management of user's listings.
- `buying_history_screen.dart`: Records of past inquiries or purchases.
- `notifications_screen.dart`: History of received notifications.
- `settings_screen.dart`: App preferences and account settings.

#### Root Screens
- `main_navigation_screen.dart`: The parent scaffold managing the bottom navigation bar and page transitions.

### `lib/widgets/` (Reusable Components)
- `luxury_field.dart`: Custom styled text inputs for a premium feel.
- `map_picker.dart`: Interactive widget for selecting a vehicle's location.
- `media_viewer.dart`: Full-screen gallery for car photos and videos.
- `review_dialog.dart`: UI for submitting ratings and comments.
- `shimmer_loading.dart`: Premium loading placeholders for a smooth UX.

---

## 5. Core Features Details
### **1. AI-Powered Listing (VIN Decoding)**
Sellers can simply enter a VIN, and the app automatically populates make, model, year, and engine specifications using `vin_service.dart`.

### **2. Real-Time Interactions**
The chat system uses Firestore snapshots for instant messaging, ensuring buyers and sellers can communicate without lag.

### **3. Advanced Location Discovery**
Integrated maps allow users to see cars physically near them, making test drives easier to arrange.

### **4. Premium Media Handling**
By offloading media to Cloudinary, the app ensures fast load times for high-resolution car photos and 4K walk-around videos.

### **5. Design System & UI Aesthetics**
- **Luxury Theme:** Uses a curated palette featuring deep Navy (`#101322`), premium Purple (`#6C63FF`), and soft off-white (`#F7F7FC`).
- **Micro-interactions:** Utilizes `HapticFeedback` for tactile responses on navigation and button presses.
- **Glassmorphism:** Employs blurred backgrounds and translucent layers to create depth.
- **Dynamic Feedback:** Uses Shimmer loading states and animated transitions (via `AnimatedSwitcher` and `AnimatedContainer`) to provide a high-end feel.

---

## 6. Advanced Logic & Implementation

### **VIN Decoding Logic (`VinService`)**
- **Checksum Validation:** Before hitting the external API, the app performs a local 17-character checksum validation using transliteration and weights. This ensures the VIN is physically possible.
- **External API:** Uses the [NHTSA VPIC API](https://vpic.nhtsa.dot.gov/api/) for extended vehicle data.
- **Fallback:** If the API is down, the app still allows the VIN if it passes the local checksum.

### **Media Management (`CloudinaryService`)**
- **Direct Uploads:** Uses multipart REST requests to upload media directly from the device to Cloudinary.
- **Resource Types:** Automatically detects if a file is an image or video and uses the correct Cloudinary endpoint.
- **Thumbnails:** Dynamically generates video thumbnails by manipulating the file extension in the URL.

### **Geo-Search Logic (`ListingService`)**
- **Hybrid Filtering:** To avoid the requirement for complex Firestore composite indices, the app uses a hybrid approach:
    1.  A range query on **Latitude** is performed in Firestore.
    2.  **Longitude** and **Radius** (distance) filtering are performed in-memory on the client side using the `Geolocator` package.

---

## 7. Data Architecture (Firestore)

### **Collections & Schemas**
- **`users` (Collection):** Stores profile data (UID, name, email, avatar).
    - **`favorites` (Sub-collection):** Document per listing ID that the user has starred.
    - **`listings` (Sub-collection):** References to listings created by this user.
- **`listings` (Collection):** The source of truth for all car data.
    - **`questions` (Sub-collection):** Stores Q&A threads associated with a specific car.
- **`chat_rooms` (Collection):** Manages metadata for active chats (participants, last message).
    - **`messages` (Sub-collection):** The actual message history.
- **`notifications` (Collection):** Stores notification logs for each user.

---

## 8. Setup & Configuration

### **Firebase Setup**
1.  Create a Firebase project.
2.  Enable Email/Google Authentication.
3.  Set up Firestore in "Native Mode".
4.  Configure `firebase_options.dart` using the FlutterFire CLI, then copy the generated values into the local `.env` file used by the app.

### **Cloudinary Setup**
1.  Create a Cloudinary account.
2.  Go to **Settings > Upload > Upload Presets**.
3.  Create an **Unsigned** upload preset.
4.  Add `CLOUDINARY_CLOUD_NAME` and `CLOUDINARY_UPLOAD_PRESET` to the local `.env` file.

### **Environment Keys**
Ensure you have the following configured in your environment or config files:
- `Cloud Name`: Found in Cloudinary Dashboard.
- `Upload Preset`: Found in Cloudinary Settings.
- `Maps API Key`: (If using restricted Map tiles).

### **Local Environment File**
The app expects a root-level `.env` file for runtime config. See `README.md` for the full key list.

---
*Generated by Autonova Documentation Assistant*
