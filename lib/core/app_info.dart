/// Kept equal to the version in pubspec.yaml (a test checks it).
const appVersion = '1.1.0';
const appBuild = 10;

/// The documents and their lists are read from GitHub, for all students from the branch "main".
/// `flutter build apk --dart-define=BRANCH=name` makes a test app that reads them from another branch.
const _branch = String.fromEnvironment('BRANCH', defaultValue: 'main');
const contentBase = 'https://raw.githubusercontent.com/UglyAssCock/Study-DZ/$_branch';

const facebookUrl = 'https://www.facebook.com/profile.php?id=61597876481906';
const tiktokUrl = 'https://www.tiktok.com/@study.dz40';
const ministryUrl = 'https://www.education.gov.dz';
