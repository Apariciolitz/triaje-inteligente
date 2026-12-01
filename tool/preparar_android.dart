// Ajusta el nombre visible de la app después de `flutter create .`
// Uso: dart run tool/preparar_android.dart
import 'dart:io';

void main() {
  const nombre = 'Triaje Inteligente';
  final manifest = File('android/app/src/main/AndroidManifest.xml');
  if (!manifest.existsSync()) {
    stderr.writeln('No existe android/: ejecute primero flutter create (ver README).');
    exit(1);
  }
  final m = manifest.readAsStringSync().replaceFirst(RegExp(r'android:label="[^"]*"'), 'android:label="$nombre"');
  manifest.writeAsStringSync(m);
  stdout.writeln('Android: nombre visible -> $nombre');

  // Google Play exige targetSdk 36 (Android 16) para apps nuevas desde el 31/08/2026.
  for (final ruta in ['android/app/build.gradle.kts', 'android/app/build.gradle']) {
    final g = File(ruta);
    if (!g.existsSync()) continue;
    final linea = RegExp(r'targetSdk[^\n]*').firstMatch(g.readAsStringSync())?.group(0) ?? '(no encontrado)';
    stdout.writeln('Android: $linea  -> para Play Store debe resolver a 36 o más.');
    final num = int.tryParse(RegExp(r'targetSdk\w*\s*=?\s*(\d+)').firstMatch(linea)?.group(1) ?? '');
    if (num != null && num < 36) {
      g.writeAsStringSync(g.readAsStringSync().replaceFirst(linea, linea.replaceFirst('$num', '36')));
      stdout.writeln('Android: targetSdk actualizado de $num a 36.');
    }
  }

  final web = File('web/manifest.json');
  if (web.existsSync()) {
    final w = web.readAsStringSync()
        .replaceFirst(RegExp(r'"name":\s*"[^"]*"'), '"name": "$nombre"')
        .replaceFirst(RegExp(r'"short_name":\s*"[^"]*"'), '"short_name": "Triaje"');
    web.writeAsStringSync(w);
    stdout.writeln('Web: nombre -> $nombre');
  }
  final index = File('web/index.html');
  if (index.existsSync()) {
    index.writeAsStringSync(index.readAsStringSync().replaceFirst(RegExp(r'<title>[^<]*</title>'), '<title>$nombre</title>'));
  }
}
