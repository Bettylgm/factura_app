import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../services/facturas_service.dart';
import '../../widgets/ui.dart';

class VerificarQrScreen extends StatefulWidget {
  const VerificarQrScreen({super.key});

  @override
  State<VerificarQrScreen> createState() => _VerificarQrScreenState();
}

class _VerificarQrScreenState extends State<VerificarQrScreen> {
  final _camara = MobileScannerController(formats: [BarcodeFormat.qrCode]);

  bool _procesando = false;

  @override
  void dispose() {
    _camara.dispose();
    super.dispose();
  }
  Future<void> _alDetectar(BarcodeCapture captura) async {
    if (_procesando || captura.barcodes.isEmpty) return;
    final texto = captura.barcodes.first.rawValue;
    if (texto == null || texto.isEmpty) return;

    _procesando = true;
    await _camara.stop(); // pausa la cámara mientras se consulta
    await _verificar(() => FacturasService().verificarQr(texto));
  }

  Future<void> _escribirNcf() async {
    final control = TextEditingController();
    final ncf = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Verificar por e-NCF'),
        content: TextField(
          controller: control,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(hintText: 'E310000000001'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, control.text.trim()),
              child: const Text('Verificar')),
        ],
      ),
    );
    control.dispose();
    if (ncf == null || ncf.isEmpty || _procesando) return;
    _procesando = true;
    await _camara.stop();
    await _verificar(() => FacturasService().verificarNcf(ncf));
  }

  Future<void> _verificar(
      Future<Map<String, dynamic>> Function() consulta) async {
    try {
      final r = await consulta();
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => _ResultadoVerificacion(r),
      );
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      _procesando = false;
      if (mounted) await _camara.start();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verificar factura'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flashlight_on),
            tooltip: 'Linterna',
            onPressed: () => _camara.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(controller: _camara, onDetect: _alDetectar),
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: Column(
              children: [
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      'Apunta al código QR del PDF de la factura.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton.tonalIcon(
                  onPressed: _escribirNcf,
                  icon: const Icon(Icons.keyboard),
                  label: const Text('Escribir el e-NCF'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultadoVerificacion extends StatelessWidget {
  final Map<String, dynamic> r;
  const _ResultadoVerificacion(this.r);

  @override
  Widget build(BuildContext context) {
    final encontrada = r['encontrada'] == true;
    final valida = r['valida'] == true;
    final color = valida ? Colors.green : Colors.red;
    final coincidencias = (r['coincidencias'] as Map?) ?? {};
    final factura = (r['factura'] as Map?) ?? {};
    const nombres = {
      'rnc_emisor': 'RNC del emisor',
      'monto_total': 'Monto total',
      'fecha_emision': 'Fecha de emisión',
      'codigo_seguridad': 'Código de seguridad',
    };

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(valida ? Icons.verified : Icons.gpp_bad, size: 72, color: color),
            const SizedBox(height: 8),
            Text(
              !encontrada
                  ? 'Factura no encontrada'
                  : valida
                  ? 'Factura válida'
                  : 'La factura NO coincide',
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(color: color),
            ),
            if ((r['mensaje'] ?? '').toString().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(r['mensaje'].toString(), textAlign: TextAlign.center),
            ],
            const SizedBox(height: 16),
            if (r['ncf'] != null)
              ListTile(
                dense: true,
                title: const Text('e-NCF'),
                trailing: Text(r['ncf'].toString()),
              ),
            if (factura['total'] != null)
              ListTile(
                dense: true,
                title: const Text('Total'),
                trailing: Text(rd(factura['total'] as num?)),
              ),
            for (final c in nombres.entries)
              if (coincidencias.containsKey(c.key))
                ListTile(
                  dense: true,
                  leading: Icon(
                    coincidencias[c.key] == true
                        ? Icons.check_circle
                        : Icons.cancel,
                    color: coincidencias[c.key] == true
                        ? Colors.green
                        : Colors.red,
                  ),
                  title: Text(c.value),
                ),
            if (encontrada)
              ListTile(
                dense: true,
                leading: const Icon(Icons.person),
                title: Text(r['es_mia'] == true
                    ? 'Emitida por ti'
                    : 'Emitida por otro usuario'),
              ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Escanear otra'),
            ),
          ],
        ),
      ),
    );
  }
}