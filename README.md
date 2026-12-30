<div align="center">

<img src="LifePocket/Assets.xcassets/AppIcon.appiconset/LifePocket-Logo.png" alt="Life Pocket logo" width="120">

# Life Pocket

**Your daily wins in one place.**

</div>

An iOS and iPadOS app for planning your day, capturing thoughts, managing money, and growing at your own pace.

## Contents

- [Features](#features)
- [Requirements](#requirements)
- [Getting Started](#getting-started)
- [Project Structure](#project-structure)
- [Architecture](#architecture)
- [License](#license)

## Features

| Tab | What's inside |
| --- | --- |
| **Home** | Daily wins, up to six customizable widgets, and quick habit check-ins |
| **Plan** | Tasks with status and priority, habits with streaks and a calendar, and a Focus timer |
| **Capture** | A journal with moods and searchable, pinnable notes |
| **Finance** | Income and expenses with charts by day, week, month, and year |
| **Growth** | Personal goals with milestones, a reading list, a meditation timer, and affirmations |

Also included:

- Focus and meditation timers on the Lock Screen and in the Dynamic Island
- Light, dark, and system appearance
- Wallpapers with adjustable dimming and solid background colors
- A wide choice of currencies

## Requirements

- iOS or iPadOS 17.0 or later
- A recent version of Xcode that supports the `.xcproj` project format

## Getting Started

1. Clone the repository:

   ```bash
   git clone https://github.com/Min-Pyae/LifePocket.git
   cd LifePocket
   ```

2. Open `LifePocket.xcodeproj` in Xcode.
3. Build and run the app on your iOS simulator or physical device (recommended for better results).

## Project Structure

```text
LifePocket/
├── Config/                  # Info.plist files for the app and widget extension
├── LifePocket/
│   ├── App/                 # Root navigation and launch screen
│   ├── Core/
│   │   ├── Data/            # Starter content and preview data
│   │   ├── Design/          # Theme, colors, motion, and shared components
│   │   ├── Models/          # SwiftData models and schema
│   │   └── Services/        # Timers, analytics, preferences, haptics, and sound
│   ├── Features/            # One folder per feature
│   │   ├── Affirmations/
│   │   ├── Finance/
│   │   ├── Focus/
│   │   ├── Goals/
│   │   ├── Habits/
│   │   ├── Home/
│   │   ├── Journal/
│   │   ├── LifeHub/         # The Growth tab
│   │   ├── Mental/          # Meditation
│   │   ├── Notes/
│   │   ├── Reading/
│   │   ├── Settings/
│   │   └── Todos/
│   ├── Resources/           # Sound files
│   ├── Assets.xcassets/     # Colors, icons, and images
│   └── LifePocketApp.swift  # App entry point
├── LifePocketWidgets/       # Live Activity widget extension
├── Shared/                  # Types shared by the app and the extension
├── LifePocketTests/         # Unit tests
└── LifePocketUITests/       # UI tests
```

## Architecture

- **SwiftUI** for the interface, with **Observation** for shared state
- **SwiftData** for on-device storage
- **Swift Charts** for finance charts
- **ActivityKit** and **WidgetKit** for Live Activities
- **UserNotifications** for timer alerts

`FocusTimerCoordinator` owns both timers and keeps their saved state, Live Activities, and notifications in sync. Shared styling lives in `Core/Design` and uses the `LP` prefix.

## License

Copyright © 2026 Min Pyae. All rights reserved. See [LICENSE](LICENSE) for details.
