# Theme System

Theme Studio lets the app customize persisted device-local theme tokens and preview them live.

## Main Files

- Theme tokens: [theme_customization.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/app/theme/theme_customization.dart)
- Controller: [theme_customization_controller.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/app/theme/theme_customization_controller.dart)
- Theme application: [app_theme.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/app/theme/app_theme.dart)
- Theme Studio page: [theme_customization_page.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/features/shell/presentation/pages/theme_customization_page.dart)

## Current Token Groups

- primary color
- background
- footer/header navbar
- button
- surface/card
- border/outline
- muted text
- selected/active
- input fill
- success
- warning
- error
- table header
- disabled/inactive
- icon/accent
- overlay/scrim

## Maintenance Rules

- add new theme knobs as tokens first
- preview widgets should stay in Theme Studio widgets, not in the controller
- persistence should stay controller-driven
- keep theme application centralized in `app_theme.dart`
