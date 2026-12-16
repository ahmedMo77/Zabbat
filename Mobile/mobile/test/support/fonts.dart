import 'dart:io';

/// Resolves a font that lives in the `ui_kit` package, in every layout this
/// repo has been checked out in: `mobile/` next to `packages/`, or
/// `apps/mobile_app/` under a monorepo root.
String uiKitFontPath(String fileName) {
  for (final candidate in <String>[
    '../packages/ui_kit/assets/fonts/$fileName',
    '../../packages/ui_kit/assets/fonts/$fileName',
  ]) {
    if (File(candidate).existsSync()) return candidate;
  }
  var dir = Directory.current;
  for (var i = 0; i < 4; i++) {
    final path = '${dir.path}/packages/ui_kit/assets/fonts/$fileName';
    if (File(path).existsSync()) return path;
    dir = dir.parent;
  }
  throw FileSystemException('ui_kit font not found', fileName);
}
