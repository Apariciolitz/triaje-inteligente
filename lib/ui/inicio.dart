import 'dart:async';
import 'package:flutter/material.dart';
import '../core/datos.dart';
import '../estado/proveedor.dart';
import 'comunes.dart';
import 'explicacion.dart';
import 'registro.dart';
import 'reglas.dart';
import 'sala.dart';
import 'tablero.dart';
import 'triaje.dart';

class Seccion {
  final String id;
  final String titulo;
  final IconData icono;
  final IconData iconoActivo;
  final String? corto; // etiqueta en la barra inferior del celular
  const Seccion(this.id, this.titulo, this.icono, this.iconoActivo, {this.corto});
  String get etiqueta => corto ?? titulo;
}

const _secciones = [
  Seccion('triaje', 'Triaje', Icons.assignment_ind_outlined, Icons.assignment_ind),
  Seccion('sala', 'Sala de espera', Icons.groups_outlined, Icons.groups, corto: 'Sala'),
  Seccion('explicacion', 'Explicación', Icons.chat_bubble_outline, Icons.chat_bubble),
  Seccion('tablero', 'Tablero', Icons.insights_outlined, Icons.insights),
  Seccion('registro', 'Registro', Icons.list_alt_outlined, Icons.list_alt),
  Seccion('reglas', 'Validaciones', Icons.rule_outlined, Icons.rule, corto: 'Validar'),
];

List<Seccion> seccionesDe(Rol r) => switch (r) {
      Rol.comite => _secciones.where((s) => s.id != 'triaje' && s.id != 'sala' && s.id != 'explicacion').toList(),
      _ => _secciones,
    };

class PantallaInicio extends StatefulWidget {
  const PantallaInicio({super.key});
  @override
  State<PantallaInicio> createState() => _PantallaInicioState();
}

class _PantallaInicioState extends State<PantallaInicio> {
  int _indice = 0;
  Timer? _t;
  static const _inactividadMin = 15;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 20), (_) {
      if (!mounted) return;
      final s = Estado.de(context);
      if (s.usuario != null && DateTime.now().difference(s.ultimaActividad).inMinutes >= _inactividadMin) {
        s.cerrarSesion(inactividad: true);
      } else {
        setState(() {}); // refresca tiempos de espera
      }
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Widget _pagina(String id) => switch (id) {
        'triaje' => const PaginaTriaje(),
        'sala' => const PaginaSala(),
        'explicacion' => const PaginaExplicacion(),
        'tablero' => const PaginaTablero(),
        'registro' => const PaginaRegistro(),
        _ => const PaginaReglas(),
      };

  Future<void> _menu(BuildContext context, String op) async {
    final s = Estado.de(context);
    if (op == 'salir') {
      s.cerrarSesion();
    } else if (op == 'borrar') {
      if (await confirmar(context, 'Borrar datos de prueba', 'Se eliminarán los pacientes, decisiones y registros de auditoría guardados en este dispositivo.', palabra: 'BORRAR', boton: 'Borrar')) {
        await s.reiniciar();
        if (context.mounted) aviso(context, 'Datos de prueba eliminados.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Estado.de(context);
    final u = s.usuario!;
    final secciones = seccionesDe(u.rol);
    final pedida = s.seccionPedida;
    if (pedida != null) {
      final i = secciones.indexWhere((x) => x.id == pedida);
      if (i >= 0) _indice = i;
      s.seccionPedida = null;
    }
    if (_indice >= secciones.length) _indice = 0;
    final actual = secciones[_indice];
    final ancho = MediaQuery.sizeOf(context).width >= 840;

    final cuerpo = Container(
      color: Colors.white,
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1280),
        child: KeyedSubtree(key: ValueKey(actual.id), child: _pagina(actual.id)),
      ),
    );

    return Listener(
      onPointerDown: (_) => s.ultimaActividad = DateTime.now(),
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colores.navy,
          foregroundColor: Colors.white,
          titleSpacing: 16,
          title: Row(children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.local_hospital, color: Colores.navy, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                const Text('Triaje Inteligente', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
                Text(ancho ? 'Servicio de Emergencia · ${actual.titulo}' : actual.titulo, style: const TextStyle(fontSize: 12.5, color: Colors.white70), overflow: TextOverflow.ellipsis),
              ]),
            ),
          ]),
          actions: [
            PopupMenuButton<String>(
              tooltip: 'Cuenta',
              icon: const Icon(Icons.account_circle_outlined),
              onSelected: (op) => _menu(context, op),
              itemBuilder: (_) => [
                PopupMenuItem<String>(
                  enabled: false,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(u.nombre, style: const TextStyle(fontWeight: FontWeight.w700, color: Colores.texto)),
                    Text(rolTexto(u.rol), style: const TextStyle(fontSize: 12.5, color: Colores.tenue)),
                  ]),
                ),
                const PopupMenuDivider(),
                if (u.rol == Rol.jefe) const PopupMenuItem(value: 'borrar', child: ListTile(contentPadding: EdgeInsets.zero, leading: Icon(Icons.delete_outline), title: Text('Borrar datos de prueba'))),
                const PopupMenuItem(value: 'salir', child: ListTile(contentPadding: EdgeInsets.zero, leading: Icon(Icons.logout), title: Text('Cerrar sesión'))),
              ],
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: ancho
            ? Row(children: [
                NavigationRail(
                  selectedIndex: _indice,
                  onDestinationSelected: (i) => setState(() => _indice = i),
                  labelType: NavigationRailLabelType.all,
                  backgroundColor: Colores.fondo,
                  indicatorColor: Colores.menta,
                  selectedIconTheme: const IconThemeData(color: Colores.teal),
                  selectedLabelTextStyle: Theme.of(context).textTheme.labelMedium!.copyWith(color: Colores.navy, fontWeight: FontWeight.w700, fontSize: 12.5),
                  unselectedLabelTextStyle: Theme.of(context).textTheme.labelMedium!.copyWith(color: Colores.tenue, fontSize: 12.5),
                  destinations: [for (final x in secciones) NavigationRailDestination(icon: Icon(x.icono), selectedIcon: Icon(x.iconoActivo), label: Text(x.titulo))],
                ),
                const VerticalDivider(width: 1, color: Colores.linea),
                Expanded(child: cuerpo),
              ])
            : cuerpo,
        bottomNavigationBar: ancho
            ? null
            : NavigationBar(
                selectedIndex: _indice,
                onDestinationSelected: (i) => setState(() => _indice = i),
                backgroundColor: Colores.fondo,
                indicatorColor: Colores.menta,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                destinations: [for (final x in secciones) NavigationDestination(icon: Icon(x.icono), selectedIcon: Icon(x.iconoActivo, color: Colores.teal), label: x.etiqueta)],
              ),
      ),
    );
  }
}
