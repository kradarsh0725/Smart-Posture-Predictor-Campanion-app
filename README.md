# Smart Posture Cap - Flutter App

## About the App
The **Smart Posture Cap** app is a comprehensive mobile application designed to connect via Bluetooth Low Energy (BLE) to a smart posture-tracking cap. It monitors your neck and spine alignment in real time, provides personalized AI-driven health insights, alerts you of poor posture, and tracks your progress over time. Utilizing dynamic 3D holographic visualizations and data analytics, it helps users build better habits and reduce long-term physical strain.

## Features of the App
- **Real-Time Bluetooth (BLE) Connectivity:** Seamlessly scans, connects, and streams sensor data from the smart cap.
- **Dynamic 3D Holographic Visualization:** An immersive, code-driven 3D holographic representation of the user's posture using native Flutter `CustomPainter`.
- **AI-Powered Health Insights:** Integrated with Groq's LLaMA 3.3 model to deliver fast, highly personalized, and medical-grade posture analysis based on the user's age and real-time sensor data.
- **Interactive Dashboard:** Features live gauge bars, 3D cap orientation visualizers, and a continuous posture scoring system.
- **Historical Logging & Analytics:** Detailed activity logs, heatmap calendars, and charts to visualize posture trends and improvements over days, weeks, and months.
- **Smart Notifications:** Real-time alerts guiding users to correct their posture immediately.
- **Onboarding & Personalization:** Custom profiles to tailor the AI recommendations and dashboard experience.

## App File Structure
The root of the Flutter project contains standard directories and configuration files:
- `/android`, `/ios`, `/web`, `/windows`, `/macos`, `/linux`: Platform-specific native code and configurations.
- `/assets`: Contains local resources, fonts, or images.
- `/lib`: The core directory containing all the Dart code for the Flutter application.
- `pubspec.yaml`: Manages the Flutter app's dependencies, assets, and versioning.
- `README.md`: This file, explaining the app architecture and components.

## `lib/` Folder Structure in Detail

The `/lib` directory follows a modular, feature-based architecture pattern, keeping models, UI, services, and state management cleanly separated:

### `main.dart`
- **`main.dart`**: The primary entry point of the Flutter application, initializing the app, themes, and root providers.

### `models/` (Data Structures)
Contains classes representing the shape of the data used throughout the application.
- **`posture_event.dart`**: Defines the data model for a single posture tracking reading (angles, timestamps, etc.).
- **`user_profile.dart`**: Manages the user's personal details (like age and preferences) used for customized insights.

### `providers/` (State Management)
Manages the reactive state of the app using the Provider package, bridging the UI and the backend services.
- **`app_provider.dart`**: The central state manager holding BLE connection status, current posture data, historical logs, and user settings.

### `screens/` (User Interface - Pages)
Contains the main full-screen views of the application.
- **`ai_insights_screen.dart`**: Displays personalized, AI-generated posture evaluations and health advice.
- **`ble_scanning_screen.dart`**: UI for discovering and connecting to nearby BLE posture cap devices.
- **`dashboard_screen.dart`**: The primary hub showing real-time posture telemetry, scores, and live visualizers.
- **`help_faq_screen.dart`**: Provides help documentation and frequently asked questions for users.
- **`landing_screen.dart`**: The splash and welcome screen that introduces the app and directs new users.
- **`personalize_screen.dart`**: Collects user information during onboarding to tailor the app's functionality.
- **`posture_log_screen.dart`**: Shows the history of posture data, including trends and activity charts.
- **`settings_screen.dart`**: Allows users to configure app preferences, notifications, and device settings.
- **`storage_screen.dart`**: Manages local data storage, export capabilities, and data clearing options.

### `services/` (Core Logic & External Integrations)
Handles interactions with external APIs, hardware, and system-level operations.
- **`ble_service.dart`**: Manages all Bluetooth communication, data parsing, and hardware interactions.
- **`groq_service.dart`**: Communicates with the Groq API (LLaMA 3.3) to fetch instantaneous AI posture analysis.
- **`notification_service.dart`**: Triggers local push notifications when prolonged poor posture is detected.

### `theme/` (Styling & Design System)
Maintains the visual identity of the app.
- **`app_theme.dart`**: Defines the colors, typography, component styles, and overall aesthetic (e.g., dark mode, glassmorphism).

### `widgets/` (Reusable UI Components)
Houses modular, reusable UI elements used across multiple screens.
- **`chart_widgets.dart`**: Renders custom graphs and charts for historical posture data visualization.
- **`faq_accordion.dart`**: An expandable/collapsible list widget used in the landing or help screens.
- **`heatmap_calendar.dart`**: A GitHub-style contribution calendar showing daily posture performance.
- **`holographic_body_painter.dart`**: A complex `CustomPainter` that draws the dynamic 3D holographic body animation.
- **`live_gauge_bar.dart`**: A visual indicator showing real-time angle metrics or posture severity.
- **`posture_cap_widget.dart`**: A 3D or graphical representation of the cap tracking device itself.
- **`posture_score_arc.dart`**: A circular progress or arc meter displaying the user's current posture score out of 100.
- **`side_drawer.dart`**: The main navigation menu sliding in from the edge of the screen.
