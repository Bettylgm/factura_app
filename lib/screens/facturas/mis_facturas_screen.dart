import 'package:flutter/material.dart';

import '../../services/facturas_service.dart';
import '../../widgets/ui.dart';
import 'factura_detalle_screen.dart';
import 'mapa_facturas_screen.dart';

class MisFacturasScreen extends StatefulWidget {
  const MisFacturasScreen({super.key});

  @override
  State<MisFacturasScreen> createState() => _MisFacturasScreenState();
}

class _MisFacturasScreenState extends State<MisFacturasScreen> {
  static const _porPagina = 20;

  String? _tipo;
  final List<Map<String, dynamic>> _facturas = [];
  int _pagina = 1;
  int _total = 0;
  bool _cargando = true;
  bool _cargandoMas = false;
  String? _error;

  bool get _hayMas => _facturas.length < _total;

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
      final r = await FacturasService()
          .listar(pagina: 1, porPagina: _porPagina, tipoEcf: _tipo);
      if (!mounted) return;
      setState(() {
        _pagina = 1;
        _total = (r['total'] as num?)?.toInt() ?? 0;
        _facturas
          ..clear()
          ..addAll((r['facturas'] as List).cast<Map<String, dynamic>>());
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _cargarMas() async {
    setState(() => _cargandoMas = true);
    try {
      final r = await FacturasService()
          .listar(pagina: _pagina + 1, porPagina: _porPagina, tipoEcf: _tipo);
      if (!mounted) return;
      setState(() {
        _pagina++;
        _facturas.addAll((r['facturas'] as List).cast<Map<String, dynamic>>());
      });
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _cargandoMas = false);
    }
  }

  void _filtrar(String? tipo) {
    setState(() => _tipo = tipo);
    _cargar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis facturas'),
        actions: [
          IconButton(
            icon: const Icon(Icons.map),
            tooltip: 'Ver en el mapa',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MapaFacturasScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                    label: const Text('Todas'),
                    selected: _tipo == null,
                    onSelected: (_) => _filtrar(null)),
                ChoiceChip(
                    label: const Text('31 · Crédito fiscal'),
                    selected: _tipo == '31',
                    onSelected: (_) => _filtrar('31')),
                ChoiceChip(
                    label: const Text('32 · Consumo'),
                    selected: _tipo == '32',
                    onSelected: (_) => _filtrar('32')),
              ],
            ),
          ),
          Expanded(child: _contenido()),
        ],
      ),
    );
  }

  Widget _contenido() {
    if (_cargando) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(_error!, textAlign: TextAlign.center),
          TextButton(onPressed: _cargar, child: const Text('Reintentar')),
        ]),
      );
    }
    if (_facturas.isEmpty) {
      return const Center(
        child: Text('Aún no hay facturas.\nEmite una desde el inicio.',
            textAlign: TextAlign.center),
      );
    }
    return RefreshIndicator(
      onRefresh: _cargar,
      child: ListView.separated(
        itemCount: _facturas.length + (_hayMas ? 1 : 0),
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (_, i) {
          if (i == _facturas.length) {
            return Padding(
              padding: const EdgeInsets.all(12),
              child: Center(
                child: _cargandoMas
                    ? const CircularProgressIndicator()
                    : OutlinedButton(
                  onPressed: _cargarMas,
                  child: Text(
                      'Cargar más (${_facturas.length} de $_total)'),
                ),
              ),
            );
          }
          final f = _facturas[i];
          final receptor = f['receptor'] as Map?;
          final cliente = (receptor?['razon_social'] ?? '').toString();
          return ListTile(
            leading: CircleAvatar(child: Text('${f['tipo_ecf'] ?? '?'}')),
            title: Text((f['ncf'] ?? 'Sin e-NCF').toString()),
            subtitle: Text(
                '${cliente.isEmpty ? 'Consumidor final' : cliente}\n${f['fecha_emision'] ?? ''}'),
            isThreeLine: true,
            trailing: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(rd(f['total'] as num?),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                EstadoDgii(f['estado_dgii']?.toString()),
              ],
            ),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) =>
                      FacturaDetalleScreen(id: f['id'] as String)),
            ),
          );
        },
      ),
    );
  }
}