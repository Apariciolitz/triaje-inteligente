// Genera capturas reales de la app para la presentación (datos ficticios).
// No forma parte de las pruebas normales. Uso:
//   flutter test --update-goldens test_capturas
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triaje_inteligente/core/datos.dart';
import 'package:triaje_inteligente/core/identidad.dart';
import 'package:triaje_inteligente/estado/app_state.dart';
import 'package:triaje_inteligente/estado/entidades.dart';
import 'package:triaje_inteligente/main.dart';
import 'package:triaje_inteligente/ui/sala.dart';
import 'package:triaje_inteligente/ui/comunes.dart';

Future<void> _cargarFuentes() async {
  final dir = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  Future<ByteData> f(String n) async => ByteData.view(Uint8List.fromList(await File('$dir/$n').readAsBytes()).buffer);
  final roboto = FontLoader('Roboto');
  for (final n in ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf', 'Roboto-Black.ttf', 'Roboto-Italic.ttf', 'Roboto-Light.ttf']) {
    if (File('$dir/$n').existsSync()) roboto.addFont(f(n));
  }
  await roboto.load();
  final iconos = FontLoader('MaterialIcons')..addFont(f('MaterialIcons-Regular.otf'));
  await iconos.load();
}

Map<String, double?> _v(double pas, double pad, double fc, double fr, double t, double sat, double gl, double eva) =>
    {'pas': pas, 'pad': pad, 'fc': fc, 'fr': fr, 'temp': t, 'spo2': sat, 'glasgow': gl, 'eva': eva};

Paciente _dni(AppState s, String dni, String dv, String llegada, int haceMin) {
  final x = buscarPadron(dni)!;
  return s.registrar(tipo: TipoDoc.dni, docNum: dni, dv: dv, nombres: x.nombres, ap1: x.ap1, ap2: x.ap2, sexo: x.sexo, fnac: x.fnac, edad: edadEn(x.fnac, s.ahora), seguro: x.seguroActivo ? 'Activo' : 'Inactivo', hc: x.hc, llegada: llegada, llegadaTs: s.ahora.subtract(Duration(minutes: haceMin)));
}

void _clinico(AppState s, Paciente p, String motivo, Map<String, double?> v) {
  s.guardarClinico(p, motivo: motivo, vit: v, noMedido: {}, vitRaw: v.map((k, x) => MapEntry(k, x.toString().replaceAll('.0', '').replaceAll('.', ','))));
}

void _decidir(AppState s, Paciente p) => s.decidir(p, prior: s.sugerenciaVisible(p)!.prioridad, aceptada: true);

Future<AppState> _escenario() async {
  registroLocal.clear();
  final s = AppState()..usuarioActual = 'enfermera1';
  await s.reiniciar();
  final a = _dni(s, '08765431', '7', 'Traído por familiar o acompañante', 48);
  _clinico(s, a, 'Dolor en el pecho desde hace una hora que se extiende al brazo izquierdo, con sudoración', _v(185, 112, 118, 24, 36.8, 93, 15, 8));
  _decidir(s, a);
  s.enviarATopico(a);
  final b = _dni(s, '41239870', '5', 'Por sus propios medios', 40);
  _clinico(s, b, 'Fiebre de tres días, dolor abdominal intenso, vómitos persistentes y sangrado de encías', _v(100, 65, 112, 22, 38.9, 96, 15, 7));
  _decidir(s, b);
  final c = _dni(s, '72830461', '3', 'Por sus propios medios', 35);
  _clinico(s, c, 'Caída en moto hace dos horas, dolor e hinchazón en el tobillo derecho', _v(125, 80, 92, 18, 36.7, 98, 15, 6));
  _decidir(s, c);
  final d = _dni(s, '70345128', '0', 'Por sus propios medios', 30);
  _clinico(s, d, 'Dolor de garganta y tos leve desde hace dos días, sin fiebre', _v(118, 76, 78, 16, 36.9, 99, 15, 2));
  _decidir(s, d);
  final e = _dni(s, '45872316', '3', 'Traído por familiar o acompañante', 12);
  _clinico(s, e, 'Falta de aire y silbidos desde la mañana, no puede hablar frases completas', _v(150, 90, 116, 28, 37.2, 89, 15, 4));
  s.registrar(tipo: TipoDoc.nn, sexo: 'M', edadAprox: 35, seguro: 'Por verificar', senas: 'Ingreso por emergencia. Traído por serenazgo tras accidente de tránsito.', llegada: 'Ambulancia', llegadaTs: s.ahora.subtract(const Duration(minutes: 3)));
  s.offsetMin = 22; // simula el paso del tiempo para los tiempos de espera
  s.abrirPaciente(e.id);
  return s;
}

Future<void> _tamano(WidgetTester t, Size logico, double dpr) async {
  t.view.devicePixelRatio = dpr;
  t.view.physicalSize = logico * dpr;
}

Future<void> _foto(WidgetTester t, String nombre) async {
  await t.pump(const Duration(milliseconds: 600));
  await t.pump();
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('capturas/$nombre.png'));
}

void main() {
  setUpAll(_cargarFuentes);
  tearDown(() {});

  testWidgets('01 login', (t) async {
    await _tamano(t, const Size(1366, 768), 1.5);
    await t.pumpWidget(TriajeApp(estado: AppState()));
    await _foto(t, '01_login');
  });

  testWidgets('02 triaje con sugerencia', (t) async {
    await _tamano(t, const Size(1366, 1500), 1.5);
    final s = await _escenario();
    await t.pumpWidget(TriajeApp(estado: s));
    await _foto(t, '02_triaje_sugerencia');
  });

  testWidgets('03 sala de espera', (t) async {
    await _tamano(t, const Size(1366, 900), 1.5);
    final s = await _escenario();
    s.irASeccion('sala');
    await t.pumpWidget(TriajeApp(estado: s));
    await _foto(t, '03_sala_espera');
  });

  testWidgets('04 pantalla publica', (t) async {
    await _tamano(t, const Size(1366, 768), 1.5);
    final s = await _escenario();
    await t.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, theme: temaApp(), home: PantallaSalaPublica(estado: s)));
    await _foto(t, '04_pantalla_publica');
  });

  testWidgets('05 emergencia', (t) async {
    await _tamano(t, const Size(1366, 900), 1.5);
    final s = await _escenario();
    s.iniciarRegistro(emergencia: true);
    await t.pumpWidget(TriajeApp(estado: s));
    await _foto(t, '05_emergencia');
  });

  testWidgets('06 alta de DNI nuevo', (t) async {
    await _tamano(t, const Size(1366, 1500), 1.5);
    final s = await _escenario();
    s.iniciarRegistro();
    await t.pumpWidget(TriajeApp(estado: s));
    await t.pump();
    final campos = find.byType(TextField);
    await t.enterText(campos.at(0), '42388604');
    await t.enterText(campos.at(1), '3');
    await t.tap(find.text('Verificar identidad'));
    await t.pump(const Duration(seconds: 1));
    await t.pump();
    await _foto(t, '06_alta_dni_nuevo');
  });

  testWidgets('07 aviso cambio de paciente', (t) async {
    await _tamano(t, const Size(1366, 900), 1.5);
    final s = await _escenario();
    await t.pumpWidget(TriajeApp(estado: s));
    await t.pump();
    await t.tap(find.text('Registrar paciente'));
    await t.pump(const Duration(milliseconds: 400));
    await _foto(t, '07_aviso_cambio');
  });

  testWidgets('08 tablero', (t) async {
    await _tamano(t, const Size(1366, 1100), 1.5);
    final s = await _escenario();
    s.irASeccion('tablero');
    await t.pumpWidget(TriajeApp(estado: s));
    await _foto(t, '08_tablero');
  });

  testWidgets('09 celular triaje', (t) async {
    await _tamano(t, const Size(412, 915), 2.625);
    final s = await _escenario();
    await t.pumpWidget(TriajeApp(estado: s));
    await _foto(t, '09_celular_triaje');
  });

  testWidgets('10 celular sala', (t) async {
    await _tamano(t, const Size(412, 915), 2.625);
    final s = await _escenario();
    s.irASeccion('sala');
    await t.pumpWidget(TriajeApp(estado: s));
    await _foto(t, '10_celular_sala');
  });
}
