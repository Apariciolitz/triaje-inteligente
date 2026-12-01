// Adaptador de verificación de identidad.
//
// La app no depende de una fuente concreta: usa la interfaz ServicioIdentidad.
//  - PadronSimulado: fuente activa en el prototipo (datos ficticios).
//  - ReniecPide: conexión real, preparada pero DESACTIVADA. RENIEC solo brinda
//    su web service de datos a entidades públicas y personas jurídicas con
//    convenio de suministro de información; en producción la consulta se haría
//    desde la red del hospital a través de la PIDE (Plataforma de
//    Interoperabilidad del Estado), bajo el convenio institucional de EsSalud.
//
// Para pasar a producción basta con cambiar la línea `servicioIdentidad`.

import 'datos.dart';

enum EstadoConsulta { encontrado, noEncontrado, fallecido, servicioNoDisponible }

class ResultadoIdentidad {
  final EstadoConsulta estado;
  final PersonaPadron? persona;
  final String? detalle;
  const ResultadoIdentidad(this.estado, {this.persona, this.detalle});
}

abstract class ServicioIdentidad {
  /// Nombre de la fuente que se muestra al personal.
  String get fuente;

  /// Indica si la fuente es simulada (para avisarlo en pantalla).
  bool get simulado;

  /// Consulta un DNI ya validado (8 dígitos y dígito verificador correcto).
  Future<ResultadoIdentidad> consultar(String dni);
}

/// Fuente activa del prototipo: padrón ficticio local.
class PadronSimulado implements ServicioIdentidad {
  const PadronSimulado();

  @override
  String get fuente => 'Padrón simulado (datos ficticios)';

  @override
  bool get simulado => true;

  @override
  Future<ResultadoIdentidad> consultar(String dni) async {
    await Future<void>.delayed(const Duration(milliseconds: 450)); // latencia de red simulada
    final p = buscarPadron(dni) ?? buscarRegistroLocal(dni);
    if (p == null) return const ResultadoIdentidad(EstadoConsulta.noEncontrado);
    if (p.fallecido) return ResultadoIdentidad(EstadoConsulta.fallecido, persona: p);
    return ResultadoIdentidad(EstadoConsulta.encontrado, persona: p);
  }
}

/// Altas hechas en este hospital para DNI válidos que no figuran en el padrón
/// simulado. Se guardan en el dispositivo con su historia clínica, de modo que
/// en la siguiente atención el paciente se encuentra al verificar su DNI.
/// En producción no haría falta: RENIEC devuelve a toda persona con DNI.
final List<PersonaPadron> registroLocal = [];

PersonaPadron? buscarRegistroLocal(String dni) {
  for (final p in registroLocal) {
    if (p.dni == dni) return p;
  }
  return null;
}

/// Conexión real con RENIEC vía PIDE. Preparada, no habilitada.
///
/// Requisitos para habilitarla (a cargo de la institución, no del prototipo):
///  1. Convenio de suministro de información con RENIEC (entidad pública).
///  2. Credenciales y certificado digital otorgados para la PIDE.
///  3. Ejecutar la consulta desde la red del hospital (capa local), nunca
///     desde el celular hacia internet.
///  4. Registrar cada consulta en la auditoría (Ley N.º 29733).
class ReniecPide implements ServicioIdentidad {
  final String endpoint;
  final String? credencial;
  const ReniecPide({required this.endpoint, this.credencial});

  @override
  String get fuente => 'RENIEC vía PIDE (convenio EsSalud)';

  @override
  bool get simulado => false;

  @override
  Future<ResultadoIdentidad> consultar(String dni) async {
    // Punto de integración: aquí iría la llamada al servicio de la PIDE
    // (petición autenticada con la credencial institucional y respuesta con
    // nombres, apellidos, sexo, fecha de nacimiento y condición de fallecido).
    return const ResultadoIdentidad(
      EstadoConsulta.servicioNoDisponible,
      detalle: 'La conexión con RENIEC requiere el convenio institucional y se habilita solo en la red del hospital.',
    );
  }
}

/// Fuente usada por la app. En producción:
///   const ServicioIdentidad servicioIdentidad = ReniecPide(endpoint: '<URL de la PIDE>');
const ServicioIdentidad servicioIdentidad = PadronSimulado();
