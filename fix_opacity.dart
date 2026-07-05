import 'dart:io';

void main() {
  final dir = Directory('i:/.College stuff/Sem 2/AMP/Autonova/autonova/lib');

  for (final entity in dir.listSync(recursive: true)) {
    if (entity is File && entity.path.endsWith('.dart')) {
      final content = entity.readAsStringSync();

      var newContent = content.replaceAllMapped(
        RegExp(r'\.withOpacity\((.*?)\)'),
        (match) => '.withValues(alpha: ${match.group(1)})',
      );

      newContent = newContent.replaceAllMapped(
        RegExp(r'activeColor:(.*?)$', multiLine: true),
        (match) => 'activeTrackColor:${match.group(1)}',
      );
    }
  }
}
