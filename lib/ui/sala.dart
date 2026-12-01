import 'dart:async';
import 'package:flutter/material.dart';
import '../core/datos.dart';
import '../core/validadores.dart';
import '../estado/app_state.dart';
import '../estado/entidades.dart';
import '../estado/proveedor.dart';
import 'comunes.dart';
import 'triaje.dart';

/// Sala de espera: lista de trabajo del personal, separada de la pantalla de triaje.
class PaginaSala extends StatelessWidget {
  const PaginaSala({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Estado.de(context);
    final pendientes = s.enSala.where((p) => p.estado == 'registrado').toList();
    final enEspera = s.ordenCola().orden;
    final enAtencion = s.enSala.where((p) => p.estado == 'en_atencion').toList();

    Future<void> abrir(Paciente p) async {
      if (p.id != s.pacienteActual && !await confirmarCambioPaciente(context, s, 'Atender a ${p.id}')) return;
      s.abrirPaciente(p.id);
      s.irASeccion('triaje');
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Encabezado(
          'Sala de espera',
          'Pacientes en sala (${s.enSala.length})',
          sub: 'Orden de atención por prioridad y tiempo de espera.',
          accion: OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => PantallaSalaPublica(estado: s))),
            icon: const Icon(Icons.tv),
            label: const Text('Pantalla para la sala'),
          ),
        ),
        Tarjeta(
          titulo: 'Triaje pendiente (${pendientes.length})',
          child: pendientes.isEmpty
              ? const Text('No hay pacientes con triaje pendiente.', style: TextStyle(color: Colores.tenue))
              : Column(children: [
                  for (final p in pendientes)
                    _Fila(
                      p: p,
                      detalle: 'Llegó ${hhmm(p.llegadaTs)} · espera ${s.ahora.difference(p.llegadaTs).inMinutes} min · ${p.tieneClinico ? 'falta la decisión' : 'falta motivo y signos'}',
                      actual: p.id == s.pacienteActual,
                      boton: 'Continuar triaje',
                      alPulsar: () => abrir(p),
                    ),
                ]),
        ),
        Tarjeta(
          titulo: 'Clasificados en espera de tópico (${enEspera.length})',
          child: enEspera.isEmpty
              ? const Text('No hay pacientes clasificados en espera.', style: TextStyle(color: Colores.tenue))
              : Column(children: [
                  for (final p in enEspera)
                    () {
                      final min = s.ahora.difference(p.prioridadTs!).inMinutes;
                      final lim = pr(p.decision!.prior).limiteMin;
                      return _Fila(
                        p: p,
                        detalle: 'Clasificado hace $min min · referencia $lim min',
                        alerta: p.decision!.prior > 1 && min > lim,
                        actual: p.id == s.pacienteActual,
                        boton: 'Ver',
                        alPulsar: () => abrir(p),
                      );
                    }(),
                ]),
        ),
        Tarjeta(
          titulo: 'En atención (${enAtencion.length})',
          child: enAtencion.isEmpty
              ? const Text('Ningún tópico ocupado.', style: TextStyle(color: Colores.tenue))
              : Column(children: [
                  for (final p in enAtencion)
                    _Fila(
                      p: p,
                      detalle: 'Tópico ${p.topico} desde ${hhmm(p.inicioTs!)}',
                      actual: p.id == s.pacienteActual,
                      boton: 'Ver',
                      alPulsar: () => abrir(p),
                    ),
                ]),
        ),
      ]),
    );
  }
}

class _Fila extends StatelessWidget {
  final Paciente p;
  final String detalle;
  final bool alerta;
  final bool actual;
  final String boton;
  final VoidCallback alPulsar;
  const _Fila({required this.p, required this.detalle, this.alerta = false, this.actual = false, required this.boton, required this.alPulsar});

  @override
  Widget build(BuildContext context) {
    final edad = p.edad != null ? '${p.edad} años' : '~${p.edadAprox} años';
    final nombre = p.tipo == TipoDoc.nn ? 'No identificado' : p.nombreCompleto;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFEEF1F5)))),
      child: Row(children: [
        InsigniaPrioridad(p.decision?.prior),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${p.id} · $nombre${actual ? ' (abierto)' : ''}', style: const TextStyle(fontWeight: FontWeight.w800)),
            Text('$edad · ${p.sexo} · $detalle', style: TextStyle(color: alerta ? Colores.rojo : Colores.tenue, fontSize: 12.5, fontWeight: alerta ? FontWeight.w700 : null)),
          ]),
        ),
        const SizedBox(width: 8),
        OutlinedButton(onPressed: alPulsar, child: Text(boton)),
      ]),
    );
  }
}

/// Pantalla pública para un monitor o televisor de la sala de espera.
/// Solo muestra códigos de atención, nunca nombres (Ley N.º 29733).
class PantallaSalaPublica extends StatefulWidget {
  final AppState estado;
  const PantallaSalaPublica({super.key, required this.estado});
  @override
  State<PantallaSalaPublica> createState() => _PantallaSalaPublicaState();
}

class _PantallaSalaPublicaState extends State<PantallaSalaPublica> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    widget.estado.addListener(_refrescar);
    _t = Timer.periodic(const Duration(seconds: 15), (_) => _refrescar());
  }

  void _refrescar() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _t?.cancel();
    widget.estado.removeListener(_refrescar);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.estado;
    final llamados = s.enSala.where((p) => p.estado == 'en_atencion').toList()..sort((a, b) => b.inicioTs!.compareTo(a.inicioTs!));
    final espera = s.ordenCola().orden;
    final porTriar = s.enSala.where((p) => p.estado == 'registrado').length;
    final ancho = MediaQuery.sizeOf(context).width >= 840;

    final columnaLlamados = _Panel(
      titulo: 'Pase al tópico',
      child: llamados.isEmpty
          ? const Text('Sin llamados por ahora.', style: TextStyle(color: Colors.white70, fontSize: 18))
          : Column(children: [
              for (final p in llamados)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                  child: Row(children: [
                    Expanded(child: Text(p.id, style: const TextStyle(color: Colores.navy, fontSize: 30, fontWeight: FontWeight.w900))),
                    const Icon(Icons.arrow_forward, color: Colores.teal, size: 28),
                    const SizedBox(width: 10),
                    Text(p.topico ?? '', style: const TextStyle(color: Colores.teal, fontSize: 30, fontWeight: FontWeight.w900)),
                  ]),
                ),
            ]),
    );

    final columnaEspera = _Panel(
      titulo: 'En espera (orden de atención)',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (espera.isEmpty) const Text('No hay pacientes en espera.', style: TextStyle(color: Colors.white70, fontSize: 18)),
        for (final p in espera)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(color: Colors.white.withAlpha(20), borderRadius: BorderRadius.circular(10)),
            child: Row(children: [
              Container(width: 10, height: 52, decoration: BoxDecoration(color: pr(p.decision!.prior).color, borderRadius: const BorderRadius.horizontal(left: Radius.circular(10)))),
              const SizedBox(width: 14),
              Expanded(child: Text(p.id, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800))),
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Text('Prioridad ${pr(p.decision!.prior).romano}', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
        if (porTriar > 0)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('$porTriar paciente(s) en evaluación de triaje.', style: const TextStyle(color: Colors.white70, fontSize: 16)),
          ),
      ]),
    );

    return Scaffold(
      backgroundColor: Colores.navy,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const Icon(Icons.local_hospital, color: Colors.white, size: 34),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Servicio de Emergencia', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                  Text('Se atiende primero a los casos más graves, no por orden de llegada.', style: TextStyle(color: Colors.white70, fontSize: 15)),
                ]),
              ),
              Text(hhmm(s.ahora), style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w800)),
              const SizedBox(width: 12),
              IconButton(tooltip: 'Cerrar pantalla', onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close, color: Colors.white70)),
            ]),
            const SizedBox(height: 18),
            Expanded(
              child: SingleChildScrollView(
                child: ancho
                    ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: columnaLlamados), const SizedBox(width: 18), Expanded(child: columnaEspera)])
                    : Column(children: [columnaLlamados, const SizedBox(height: 18), columnaEspera]),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(spacing: 18, runSpacing: 8, children: [
              for (final n in [1, 2, 3, 4])
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 14, height: 14, decoration: BoxDecoration(color: pr(n).color, borderRadius: BorderRadius.circular(3))),
                  const SizedBox(width: 6),
                  Text('${pr(n).romano} · ${pr(n).corto}', style: const TextStyle(color: Colors.white, fontSize: 14)),
                ]),
              const Text('Por privacidad solo se muestra el código de atención.', style: TextStyle(color: Colors.white70, fontSize: 14)),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  final String titulo;
  final Widget child;
  const _Panel({required this.titulo, required this.child});
  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(titulo.toUpperCase(), style: const TextStyle(color: Color(0xFF9FD3D6), fontWeight: FontWeight.w800, letterSpacing: 1.2, fontSize: 15)),
      const SizedBox(height: 10),
      child,
    ]);
  }
}
