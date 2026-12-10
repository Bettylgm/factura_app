import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../services/ubicacion_service.dart';

String rd(num? v) {
  final n = (v ?? 0).toDouble();
  final partes = n.toStringAsFixed(2).split('.');
  final entero = partes[0]
      .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
  return 'RD\$$entero.${partes[1]}';
}


void mostrarError(BuildContext context, Object error) {
  var texto = error.toString();
  if (error is ApiException && error.esLimite && error.reintentarEn != null) {
    texto = '${error.mensaje}\n(Espera ${error.reintentarEn} s antes de reintentar)';
  } else if (error is! ApiException &&
      error is! UbicacionException &&
      error is! String) {
    texto = 'Ocurrió un error inesperado: $error';
  }
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(texto),
      backgroundColor: Theme.of(context).colorScheme.error,
      duration: const Duration(seconds: 5),
    ));
}


({Color color, IconData icono, String texto}) infoEstado(String? estado) {
  switch (estado) {
    case 'aceptado':
      return (color: Colors.green, icono: Icons.check_circle, texto: 'Aceptada');
    case 'aceptado_obs':
      return (
        color: Colors.orange,
        icono: Icons.check_circle_outline,
        texto: 'Aceptada c/ obs.'
      );
    case 'rechazado':
      return (color: Colors.red, icono: Icons.cancel, texto: 'Rechazada');
    default:
      return (color: Colors.blue, icono: Icons.hourglass_top, texto: 'Enviada');
  }
}

class EstadoDgii extends StatelessWidget {
  final String? estado;
  const EstadoDgii(this.estado, {super.key});

  @override
  Widget build(BuildContext context) {
    final e = infoEstado(estado);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(e.icono, size: 16, color: e.color),
        const SizedBox(width: 4),
        Text(e.texto,
            style: TextStyle(
                color: e.color, fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

void mostrarMensaje(BuildContext context, String texto) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(texto)));
}



class BotonCarga extends StatelessWidget {
  final String texto;
  final bool cargando;
  final VoidCallback? onPressed;

  const BotonCarga(
      {super.key, required this.texto, required this.cargando, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: FilledButton(
        onPressed: cargando ? null : onPressed,
        child: cargando
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5))
            : Text(texto),
      ),
    );
  }
}

class Validar {
  static String? requerido(String? v, [String campo = 'Este campo']) =>
      (v == null || v.trim().isEmpty) ? '$campo es obligatorio' : null;

  static String? correo(String? v) {
    if (v == null || v.trim().isEmpty) return 'El correo es obligatorio';
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim());
    return ok ? null : 'Correo no válido';
  }

  static String? clave(String? v) {
    if (v == null || v.isEmpty) return 'La clave es obligatoria';
    return v.length < 6 ? 'Mínimo 6 caracteres' : null;
  }

  static String? rncOpcional(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    final d = v.replaceAll('-', '').trim();
    return RegExp(r'^\d{9}$|^\d{11}$').hasMatch(d)
        ? null
        : 'El RNC debe tener 9 dígitos (o 11 si es cédula)';
  }
}