import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/catalogo_service.dart';
import '../../widgets/ui.dart';
import 'producto_form_screen.dart';

/// Módulo II — Lista de productos y servicios: buscar, filtrar, crear,
/// editar y eliminar.
class ProductosScreen extends StatefulWidget {
  const ProductosScreen({super.key});

  @override
  State<ProductosScreen> createState() => _ProductosScreenState();
}

class _ProductosScreenState extends State<ProductosScreen> {
  static const _porPagina = 20;

  final _buscar = TextEditingController();
  Timer? _espera;
  String? _tipo; // null = todos, 'producto' o 'servicio'

  final List<Map<String, dynamic>> _productos = [];
  int _pagina = 1;
  int _total = 0;
  bool _cargando = true;
  bool _cargandoMas = false;
  String? _error;

  bool get _hayMas => _productos.length < _total;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _espera?.cancel();
    _buscar.dispose();
    super.dispose();
  }

  void _alEscribir(String _) {
    _espera?.cancel();
    _espera = Timer(const Duration(milliseconds: 400), _cargar);
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final r = await CatalogoService().productos(
          q: _buscar.text.trim(), tipo: _tipo, pagina: 1, porPagina: _porPagina);
      if (!mounted) return;
      setState(() {
        _pagina = 1;
        _total = (r['total'] as num?)?.toInt() ?? 0;
        _productos
          ..clear()
          ..addAll((r['productos'] as List).cast<Map<String, dynamic>>());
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
      final r = await CatalogoService().productos(
          q: _buscar.text.trim(),
          tipo: _tipo,
          pagina: _pagina + 1,
          porPagina: _porPagina);
      if (!mounted) return;
      setState(() {
        _pagina++;
        _productos
            .addAll((r['productos'] as List).cast<Map<String, dynamic>>());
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

  Future<void> _abrirFormulario([Map<String, dynamic>? producto]) async {
    final guardo = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ProductoFormScreen(producto: producto)),
    );
    if (guardo == true) _cargar();
  }

  Future<void> _eliminar(Map<String, dynamic> p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar producto'),
        content: Text('¿Eliminar "${p['nombre']}"? No se puede deshacer.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar')),
          FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(ctx).colorScheme.error),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Eliminar')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await CatalogoService().eliminarProducto(p['id'] as String);
      if (!mounted) return;
      setState(() {
        _productos.remove(p);
        _total--;
      });
      mostrarMensaje(context, 'Producto eliminado');
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Productos y servicios')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: _buscar,
              onChanged: _alEscribir,
              decoration: const InputDecoration(
                hintText: 'Buscar por nombre, código o descripción',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          // Filtro: todos / productos / servicios.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                    label: const Text('Todos'),
                    selected: _tipo == null,
                    onSelected: (_) => _filtrar(null)),
                ChoiceChip(
                    label: const Text('Productos'),
                    selected: _tipo == 'producto',
                    onSelected: (_) => _filtrar('producto')),
                ChoiceChip(
                    label: const Text('Servicios'),
                    selected: _tipo == 'servicio',
                    onSelected: (_) => _filtrar('servicio')),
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
    if (_productos.isEmpty) {
      return Center(
        child: Text(
          _buscar.text.isEmpty && _tipo == null
              ? 'Aún no tienes productos.\nToca "Nuevo" para crear el primero.'
              : 'No hay productos que coincidan.',
          textAlign: TextAlign.center,
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _cargar,
      child: ListView.separated(
        padding: const EdgeInsets.only(bottom: 88),
        itemCount: _productos.length + (_hayMas ? 1 : 0),
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (_, i) {
          if (i == _productos.length) {
            return Padding(
              padding: const EdgeInsets.all(12),
              child: Center(
                child: _cargandoMas
                    ? const CircularProgressIndicator()
                    : OutlinedButton(
                        onPressed: _cargarMas,
                        child: Text(
                            'Cargar más (${_productos.length} de $_total)'),
                      ),
              ),
            );
          }
          final p = _productos[i];
          final esServicio = p['bien_servicio'] == 2;
          final activo = p['activo'] != false;
          final detalle = [
            '${rd(p['precio'] as num?)} + ITBIS ${p['tasa_itbis'] ?? 18}%',
            if ((p['codigo'] ?? '').toString().isNotEmpty) p['codigo'],
            if ((p['categoria'] ?? '').toString().isNotEmpty) p['categoria'],
            if (!activo) 'INACTIVO',
          ].join(' · ');
          return ListTile(
            leading: CircleAvatar(
              child: Icon(esServicio ? Icons.handyman : Icons.inventory_2),
            ),
            title: Text((p['nombre'] ?? '').toString()),
            subtitle: Text(detalle),
            onTap: () => _abrirFormulario(p),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Eliminar',
              onPressed: () => _eliminar(p),
            ),
          );
        },
      ),
    );
  }
}