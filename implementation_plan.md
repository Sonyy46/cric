# Implementation Plan — Phase 1: Flutter UI with Mock Data

We will set up the foundation of the Cricbuzz-inspired Flutter Cricket Live Score App, focusing strictly on **Phase 1** requirements: Flutter project setup, clean architecture, mock cricket data, Riverpod state management, dynamic UI with tournament grouping, and match details view.

## User Review Required

> [!NOTE]
> In Phase 1, no Firebase services or CricAPI network endpoints will be called. All live score updates and match lists are driven by strongly typed mock data in Riverpod providers to establish UI components, design patterns, and navigation flow first.

## Proposed Architecture & Directory Structure

```text
c:\Users\Surender\cric/
├── pubspec.yaml
├── lib/
│   ├── core/
│   │   ├── constants/
│   │   │   ├── app_colors.dart
│   │   │   └── app_styles.dart
│   │   ├── errors/
│   │   │   └── failures.dart
│   │   └── utils/
│   │       └── formatters.dart
│   ├── models/
│   │   ├── match_model.dart
│   │   └── team_model.dart
│   ├── services/
│   │   ├── api/
│   │   │   └── cric_api_service.dart (stubbed for future phase)
│   │   └── firebase/
│   │       └── firestore_service.dart (stubbed for future phase)
│   ├── repositories/
│   │   ├── match_repository.dart
│   │   └── mock_match_repository.dart
│   ├── providers/
│   │   └── match_provider.dart
│   ├── screens/
│   │   ├── home/
│   │   │   └── home_screen.dart
│   │   └── match_details/
│   │       └── match_details_screen.dart
│   ├── widgets/
│   │   ├── tournament_section.dart
│   │   ├── match_card.dart
│   │   ├── team_score_widget.dart
│   │   ├── live_badge.dart
│   │   └── empty_matches_widget.dart
│   └── main.dart
```

---

## Proposed Changes

### Project Initialization

#### [NEW] [pubspec.yaml](file:///c:/Users/Surender/cric/pubspec.yaml)
- Define Flutter application dependencies:
  - `flutter_riverpod: ^2.5.1` (State management)
  - `google_fonts: ^6.1.0` (Modern typography - Outfit / Inter)
  - `intl: ^0.19.0` (Date/time formatting)
  - `cupertino_icons: ^1.0.8`

---

### Core & Models

#### [NEW] [match_model.dart](file:///c:/Users/Surender/cric/lib/models/match_model.dart)
- Data model for cricket match matching the future Firestore payload shape:
  - `matchId`, `seriesId`, `seriesName`, `status` ('live', 'completed', 'upcoming')
  - `team1` & `team2` (`TeamModel`)
  - `team1Score`, `team1Overs`, `team2Score`, `team2Overs`
  - `battingTeamId` or `battingTeamName` (indicator for who is batting)
  - `statusText` (e.g., "MI need 12 runs in 16 balls", "IND won by 6 wickets")
  - `venue`, `matchDate`, `updatedAt`

#### [NEW] [team_model.dart](file:///c:/Users/Surender/cric/lib/models/team_model.dart)
- Data model for cricket teams (`name`, `shortName`, `logoUrl`, `flagColorHex`).

---

### Repositories & State Management

#### [NEW] [match_repository.dart](file:///c:/Users/Surender/cric/lib/repositories/match_repository.dart) & [mock_match_repository.dart](file:///c:/Users/Surender/cric/lib/repositories/mock_match_repository.dart)
- `MatchRepository` interface and mock implementation returning live match data grouped by tournament/series (e.g. IPL 2026, Asia Cup 2026, T20 World Cup).

#### [NEW] [match_provider.dart](file:///c:/Users/Surender/cric/lib/providers/match_provider.dart)
- Riverpod `StateNotifierProvider` or `StreamProvider` exposing:
  - Live matches stream/state
  - Grouped tournament matches state (`Map<String, List<MatchModel>>`)
  - Filter state (All / Live / Upcoming / Completed)
  - Refresh action simulation

---

### UI Screens & Reusable Widgets

#### [NEW] [live_badge.dart](file:///c:/Users/Surender/cric/lib/widgets/live_badge.dart)
- Animated red "LIVE" indicator badge with pulsing dot effect.

#### [NEW] [team_score_widget.dart](file:///c:/Users/Surender/cric/lib/widgets/team_score_widget.dart)
- Team row displaying team short name, flag/badge avatar, score, overs, and batting indicator dot.

#### [NEW] [match_card.dart](file:///c:/Users/Surender/cric/lib/widgets/match_card.dart)
- Card displaying teams, current scores, overs, status text, venue, and live badge. Tapping opens Match Details.

#### [NEW] [tournament_section.dart](file:///c:/Users/Surender/cric/lib/widgets/tournament_section.dart)
- Header displaying Series/Tournament name with a list/carousel of `MatchCard` widgets.

#### [NEW] [home_screen.dart](file:///c:/Users/Surender/cric/lib/screens/home/home_screen.dart)
- Modern Cricbuzz-style UI header ("CRICKET LIVE SCORES"), search/filter pills, live match ticker, and tournament grouped list. Includes empty state ("No live matches right now.") and pull-to-refresh.

#### [NEW] [match_details_screen.dart](file:///c:/Users/Surender/cric/lib/screens/match_details/match_details_screen.dart)
- Match overview tab showing summary scorecards, team details, venue, date/time, run rate, target summary, and recent balls tracker.

#### [NEW] [main.dart](file:///c:/Users/Surender/cric/lib/main.dart)
- App entry point wrapped with `ProviderScope`, configured with high-contrast Dark Modern Theme.

---

## Verification Plan

### Automated / Build Tests
- Run `flutter pub get` to resolve all dependencies.
- Run `flutter analyze` to ensure zero compilation or null-safety warnings.

### Manual / Visual Verification
- Run `flutter run -d chrome` or `flutter build web` to launch and test the web application locally.
- Test tapping on match cards to ensure seamless navigation to Match Details screen and back.
- Verify tournament grouping layout and live badge animations.
