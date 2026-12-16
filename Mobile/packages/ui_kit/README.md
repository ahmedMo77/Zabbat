# ui_kit

The design system: the two palettes, the theme built from them, the brand marks and the widgets every
screen shares.

`Z` is the light palette and `Zd` the dark one, both reached through `context.z` so a screen never knows
which theme is active. `AppTheme.light()` and `AppTheme.dark()` build the `ThemeData` from those tokens,
and the Tajawal font ships inside the package so the app and the tests render with the same typeface.

The widgets cover the shapes the product repeats: `AppButton`, `AppTextField`, `ZCard`, `SectionHeader`,
`GradientHeader`, `StarRow`, `Pill`, `TradeBadge`, `EmptyState`, `ErrorState`, `RequestTimeline` and
`ThemeSwitchTile`, alongside `BrandMark`, `BrandWord` and `HeroArt` for the brand.
