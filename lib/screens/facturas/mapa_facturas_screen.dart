import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../services/facturas_service.dart';
import '../../widgets/ui.dart';
import 'factura_detalle_screen.dart';

class MapaFacturasScreen extends StatefulWidget {
  const MapaFacturasScreen({super.key});

  @override
  State<MapaFacturasScreen> createState() => _MapaFacturasScreenState();
}

class _MapaFacturasScreenState extends State<MapaFacturasScreen> {

  static const _santoDomingo = LatLng(18.4861, -69.9312);

  List<Map<String, dynamic>> _facturas = [];
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }


  static LatLng? _punto(Map<String, dynamic> f) {
    final u = f['ubicacion'] as Map?;
    final lat = (u?['latitud'] as num?)?.toDouble();
    final lng = (u?['longitud'] as num?)?.toDouble();
    return (lat == null || lng == null) ? null : LatLng(lat, lng);
  }


  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final r = await FacturasService().listar(pagina: 1, porPagina: 100);
      if (!mounted) return;
      setState(() => _facturas = (r['facturas'] as List)
          .cast<Map<String, dynamic>>()
          .where((f) => _punto(f) != null)
          .toList());
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  void _mostrarResumen(Map<String, dynamic> f) {
    final receptor = f['receptor'] as Map?;
    final cliente = (receptor?['razon_social'] ?? '').toString();
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text((f['ncf'] ?? 'Sin e-NCF').toString()),
                subtitle: Text(
                    '${cliente.isEmpty ? 'Consumidor final' : cliente} · ${f['fecha_emision'] ?? ''}'),
                trailing: Text(rd(f['total'] as num?),
                    style: Theme.of(ctx).textTheme.titleMedium),
              ),
              Align(
                  alignment: Alignment.centerLeft,
                  child: EstadoDgii(f['estado_dgii']?.toString())),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) =>
                            FacturaDetalleScreen(id: f['id'] as String)),
                  );
                },
                child: const Text('Ver detalle'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_cargando
            ? 'Mapa de facturas'
            : 'Mapa de facturas (${_facturas.length})'),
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
    if (_cargando) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(_error!, textAlign: TextAlign.center),
          TextButton(onPressed: _cargar, child: const Text('Reintentar')),
        ]),
      );
    }
    final puntos = _facturas.map((f) => _punto(f)!).toList();

    return FlutterMap(
      options: MapOptions(
        initialCenter: puntos.isEmpty ? _santoDomingo : puntos.first,
        initialZoom: 12,
        initialCameraFit: puntos.isEmpty
            ? null
            : CameraFit.coordinates(
          coordinates: puntos,
          padding: const EdgeInsets.all(60),
          maxZoom: 16,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'do.itla.factura_app',
        ),
        MarkerLayer(
          markers: [
            for (final f in _facturas)
              Marker(
                point: _punto(f)!,
                width: 44,
                height: 44,
                child: GestureDetector(
                  onTap: () => _mostrarResumen(f),
                  child: Icon(Icons.location_on,
                      size: 44,
                      color: infoEstado(f['estado_dgii']?.toString()).color),
                ),
              ),
          ],
        ),
        const SimpleAttributionWidget(
          source: Text('OpenStreetMap contributors'),
        ),
        if (puntos.isEmpty)
          const Center(
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Aún no hay facturas con ubicación.'),
              ),
            ),
          ),
      ],
    );
  }
}