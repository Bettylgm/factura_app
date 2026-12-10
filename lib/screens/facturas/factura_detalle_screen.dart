import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/facturas_service.dart';
import '../../widgets/ui.dart';

class FacturaDetalleScreen extends StatefulWidget {
  final String id;
  const FacturaDetalleScreen({super.key, required this.id});

  @override
  State<FacturaDetalleScreen> createState() => _FacturaDetalleScreenState();
}

class _FacturaDetalleScreenState extends State<FacturaDetalleScreen> {
  Map<String, dynamic>? _factura;
  bool _cargando = true;
  String? _error;
  bool _abriendoPdf = false;
  bool _compartiendo = false;


  Map<String, dynamic>? _link;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final f = await FacturasService().detalle(widget.id);
      if (mounted) setState(() => _factura = f);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  // =================== PDF ===================

  Future<void> _abrirPdf() async {
    setState(() => _abriendoPdf = true);
    try {
      final bytes = await FacturasService().pdf(widget.id);
      final carpeta = await getTemporaryDirectory();
      final nombre = (_factura?['ncf'] ?? widget.id).toString();
      final archivo = File('${carpeta.path}/factura_$nombre.pdf');
      await archivo.writeAsBytes(bytes, flush: true);

      final r = await OpenFilex.open(archivo.path, type: 'application/pdf');
      if (r.type != ResultType.done && mounted) {
        mostrarError(context,
            'No se encontró una app para abrir PDF en este teléfono. Usa "Compartir" → "Abrir en el navegador".');
      }
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _abriendoPdf = false);
    }
  }

  // =================== Compartir ===================

  Future<void> _compartir() async {
    setState(() => _compartiendo = true);
    try {
      _link ??= await FacturasService().compartir(widget.id, horas: 24);
      if (!mounted) return;
      _mostrarOpciones(_link!);
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _compartiendo = false);
    }
  }

  void _mostrarOpciones(Map<String, dynamic> link) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text('Compartir factura'),
              subtitle: Text('El link abre el PDF sin iniciar sesión y vence en 24 horas.'),
            ),
            ListTile(
              leading: const Icon(Icons.chat, color: Colors.green),
              title: const Text('Enviar por WhatsApp'),
              onTap: () {
                Navigator.pop(ctx);
                _abrirUrl(link['whatsapp_url']);
              },
            ),
            ListTile(
              leading: const Icon(Icons.email),
              title: const Text('Enviar por correo'),
              onTap: () {
                Navigator.pop(ctx);
                _abrirUrl(link['mailto_url']);
              },
            ),
            ListTile(
              leading: const Icon(Icons.link),
              title: const Text('Copiar link'),
              onTap: () {
                Navigator.pop(ctx);
                Clipboard.setData(ClipboardData(text: '${link['url']}'));
                mostrarMensaje(context, 'Link copiado');
              },
            ),
            ListTile(
              leading: const Icon(Icons.open_in_browser),
              title: const Text('Abrir en el navegador'),
              onTap: () {
                Navigator.pop(ctx);
                _abrirUrl(link['url']);
              },
            ),
          ],
        ),
      ),
    );
  }


  Future<void> _abrirUrl(Object? url) async {
    if (url == null) return;
    try {
      final ok = await launchUrl(Uri.parse(url.toString()),
          mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        mostrarError(context, 'No se pudo abrir. ¿Está instalada la app?');
      }
    } catch (_) {
      if (mounted) {
        mostrarError(context, 'No se pudo abrir. ¿Está instalada la app?');
      }
    }
  }

  // =================== Pantalla ===================

  static String _cantidad(Object? c) {
    final n = (c as num?) ?? 0;
    return n == n.roundToDouble() ? n.toInt().toString() : n.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text((_factura?['ncf'] ?? 'Factura').toString()),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar',
            onPressed: _cargando ? null : _cargar,
          ),
        ],
      ),
      body: _cuerpo(),
    );
  }

  Widget _cuerpo() {
    if (_cargando && _factura == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _factura == null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(_error!, textAlign: TextAlign.center),
          TextButton(onPressed: _cargar, child: const Text('Reintentar')),
        ]),
      );
    }
    final f = _factura!;
    final tema = Theme.of(context);
    final estado = infoEstado(f['estado_dgii']?.toString());
    final receptor = f['receptor'] as Map?;
    final items = (f['items'] as List? ?? []).cast<Map>();
    final ubicacion = f['ubicacion'] as Map?;
    final lat = (ubicacion?['latitud'] as num?)?.toDouble();
    final lng = (ubicacion?['longitud'] as num?)?.toDouble();

    return RefreshIndicator(
      onRefresh: _cargar,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ---- Estado DGII ----
          Card(
            color: estado.color.withValues(alpha: 0.12),
            child: ListTile(
              leading: Icon(estado.icono, color: estado.color, size: 36),
              title: Text(estado.texto,
                  style: TextStyle(
                      color: estado.color, fontWeight: FontWeight.bold)),
              subtitle: Text((f['mensaje_dgii'] ?? 'Sin mensaje de la DGII')
                  .toString()),
            ),
          ),
          if (f['anulada'] == true)
            const Card(
              child: ListTile(
                leading: Icon(Icons.block, color: Colors.red),
                title: Text('Factura anulada con nota de crédito'),
              ),
            ),

          // ---- Datos generales ----
          Card(
            child: Column(
              children: [
                _dato('Tipo', '${f['tipo_ecf']} · ${f['tipo_nombre'] ?? ''}'),
                _dato('Fecha', f['fecha_emision']),
                _dato('Cliente', receptor?['razon_social'] ?? 'Consumidor final'),
                if ((receptor?['rnc'] ?? '').toString().isNotEmpty)
                  _dato('RNC', receptor!['rnc']),
                _dato('TrackId', f['track_id'] ?? '—'),
              ],
            ),
          ),

          // ---- Items ----
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
            child: Text('Detalle', style: tema.textTheme.titleMedium),
          ),
          Card(
            child: Column(
              children: [
                for (final it in items)
                  ListTile(
                    dense: true,
                    title: Text(
                        '${_cantidad(it['cantidad'])} × ${it['descripcion'] ?? ''}'),
                    subtitle: Text(
                        '${rd(it['precio_unitario'] as num?)} c/u · ITBIS ${it['tasa_itbis'] ?? 0}%'),
                    trailing: Text(rd(it['subtotal'] as num?)),
                  ),
                const Divider(height: 1),
                _dato('Subtotal', rd(f['subtotal'] as num?)),
                _dato('ITBIS', rd(f['total_itbis'] as num?)),
                ListTile(
                  title: const Text('TOTAL',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  trailing: Text(rd(f['total'] as num?),
                      style: tema.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),

          // ---- Ubicacion ----
          if (lat != null && lng != null) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
              child: Text('Dónde se emitió', style: tema.textTheme.titleMedium),
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: 180,
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: LatLng(lat, lng),
                    initialZoom: 15,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'do.itla.factura_app',
                    ),
                    MarkerLayer(markers: [
                      Marker(
                        point: LatLng(lat, lng),
                        width: 40,
                        height: 40,
                        child: Icon(Icons.location_on,
                            size: 40, color: estado.color),
                      ),
                    ]),
                  ],
                ),
              ),
            ),
          ],

          // ---- Acciones ----
          const SizedBox(height: 24),
          BotonCarga(
            texto: 'Ver PDF',
            cargando: _abriendoPdf,
            onPressed: _abrirPdf,
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: OutlinedButton.icon(
              onPressed: _compartiendo ? null : _compartir,
              icon: _compartiendo
                  ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.share),
              label: const Text('Compartir (WhatsApp / link)'),
            ),
          ),
          const SizedBox(height: 24),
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