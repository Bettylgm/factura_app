import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/facturas_service.dart';
import '../../widgets/ui.dart';
import 'emitir_factura_screen.dart';
import 'factura_detalle_screen.dart';

class ResultadoFacturaScreen extends StatefulWidget {
  final Map<String, dynamic> factura;
  const ResultadoFacturaScreen({super.key, required this.factura});

  @override
  State<ResultadoFacturaScreen> createState() => _ResultadoFacturaScreenState();
}

class _ResultadoFacturaScreenState extends State<ResultadoFacturaScreen> {
  late String _estado = (widget.factura['estado_dgii'] ?? 'enviado').toString();
  late String? _mensaje = widget.factura['mensaje_dgii']?.toString();
  String? _sugerencia;
  String? _errorConsulta;
  int _consultas = 0;
  StreamSubscription<Map<String, dynamic>>? _suscripcion;

  bool get _esFinal => FacturasService.esEstadoFinal(_estado);

  @override
  void initState() {
    super.initState();

    if (!_esFinal) _seguirEstado();
  }

  @override
  void dispose() {
    _suscripcion?.cancel();
    super.dispose();
  }

  void _seguirEstado() {
    _suscripcion?.cancel();
    _suscripcion =
        FacturasService().seguirEstado(widget.factura['id'] as String).listen(
      (r) {
        if (!mounted) return;
        setState(() {
          _consultas++;
          _estado = (r['estado_dgii'] ?? _estado).toString();
          _mensaje = r['mensaje_dgii']?.toString() ?? _mensaje;
          _sugerencia = r['sugerencia']?.toString();
        });
      },
      onError: (Object e) {
        if (mounted) setState(() => _errorConsulta = e.toString());
      },
      onDone: () {
        if (mounted && !_esFinal && _errorConsulta == null) {
          setState(() => _errorConsulta =
              'La DGII aún no responde. Consulta de nuevo en un momento.');
        }
      },
    );
  }

  (Color, IconData, String) _infoEstado() {
    switch (_estado) {
      case 'aceptado':
        return (Colors.green, Icons.check_circle, 'Aceptada por la DGII');
      case 'aceptado_obs':
        return (
          Colors.orange,
          Icons.check_circle_outline,
          'Aceptada con observaciones'
        );
      case 'rechazado':
        return (Colors.red, Icons.cancel, 'Rechazada por la DGII');
      default:
        return (Colors.blue, Icons.hourglass_top, 'Enviada · esperando a la DGII');
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.factura;
    final (color, icono, texto) = _infoEstado();
    final ubicacion = f['ubicacion'] as Map?;
    final receptor = f['receptor'] as Map?;
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Resultado de la DGII')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Icon(icono, size: 80, color: color),
          const SizedBox(height: 8),
          Text(texto,
              textAlign: TextAlign.center,
              style: tema.textTheme.headlineSmall?.copyWith(color: color)),

          if (!_esFinal && _errorConsulta == null) ...[
            const SizedBox(height: 16),
            const LinearProgressIndicator(),
            const SizedBox(height: 8),
            Text('Consultando el estado en la DGII… (consulta $_consultas)',
                textAlign: TextAlign.center),
          ],
          if (_errorConsulta != null) ...[
            const SizedBox(height: 16),
            Text(_errorConsulta!,
                textAlign: TextAlign.center,
                style: TextStyle(color: tema.colorScheme.error)),
            TextButton.icon(
              onPressed: () {
                setState(() => _errorConsulta = null);
                _seguirEstado();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Consultar de nuevo'),
            ),
          ],

          const SizedBox(height: 16),
          if (_mensaje != null && _mensaje!.isNotEmpty)
            Card(
              child: ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('Respuesta de la DGII'),
                subtitle: Text(_mensaje!),
              ),
            ),
          if (_sugerencia != null && _sugerencia!.isNotEmpty)
            Card(
              child: ListTile(
                leading: const Icon(Icons.lightbulb_outline),
                title: Text(_sugerencia!),
              ),
            ),
          Card(
            child: Column(
              children: [
                _dato('e-NCF', f['ncf']),
                _dato('Tipo', '${f['tipo_ecf']} · ${f['tipo_nombre'] ?? ''}'),
                _dato('Cliente',
                    receptor?['razon_social'] ?? 'Consumidor final'),
                _dato('ITBIS', rd(f['total_itbis'] as num?)),
                _dato('Total', rd(f['total'] as num?)),
                _dato('TrackId', f['track_id'] ?? '—'),
                if (ubicacion != null)
                  _dato('Ubicación',
                      '${ubicacion['latitud']}, ${ubicacion['longitud']}'),
              ],
            ),
          ),

          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                  builder: (_) =>
                      FacturaDetalleScreen(id: widget.factura['id'] as String)),
            ),
            icon: const Icon(Icons.picture_as_pdf),
            label: const Text('Ver PDF y compartir'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.home),
            label: const Text('Volver al inicio'),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.home),
            label: const Text('Volver al inicio'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const EmitirFacturaScreen()),
            ),
            icon: const Icon(Icons.add),
            label: const Text('Emitir otra'),
          ),
        ],
      ),
    );
  }

  Widget _dato(String etiqueta, Object? valor) => ListTile(
        dense: true,
        title: Text(etiqueta),
        trailing: Text((valor ?? '—').toString(),
            style: const TextStyle(fontWeight: FontWeight.w600)),
      );
}