import 'dart:io';

void main() {
  final dir = Directory('lib');
  final files = dir.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'));
  
  for (final file in files) {
    final lines = file.readAsLinesSync();
    final newLines = <String>[];
    bool changed = false;
    
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.startsWith('// ──') || trimmed.startsWith('/// ──') || trimmed.startsWith('// ┈┈') || trimmed.startsWith('// ===') || trimmed.startsWith('// ---')) {
        changed = true;
      } else {
        newLines.add(line);
      }
    }
    
    if (changed) {
      file.writeAsStringSync(newLines.join('\n') + '\n');
      print('Cleaned ${file.path}');
    }
  }
}
