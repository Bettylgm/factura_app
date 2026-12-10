import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/catalogo_service.dart';
import '../../widgets/ui.dart';
import 'cliente_form_screen.dart';

class ClientesScreen extends StatefulWidget {
  const ClientesScreen({super.key});

  @override
  State<ClientesScreen> createState() => _ClientesScreenState();
}

class _ClientesScreenState extends State<ClientesScreen> {
  static const _porPagina = 20;

  final _buscar = TextEditingController();
  Timer? _espera;

  final List<Map<String, dynamic>> _clientes = [];
  int _pagina = 1;
  int _total = 0;
  bool _cargando = true;
  bool _cargandoMas = false;
  String? _error;

  bool get _hayMas => _clientes.length < _total;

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
      final r = await CatalogoService()
          .clientes(q: _buscar.text.trim(), pagina: 1, porPagina: _porPagina);
      if (!mounted) return;
      setState(() {
        _pagina = 1;
        _total = (r['total'] as num?)?.toInt() ?? 0;
        _clientes
          ..clear()
          ..addAll((r['clientes'] as List).cast<Map<String, dynamic>>());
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
      final r = await CatalogoService().clientes(
          q: _buscar.text.trim(), pagina: _pagina + 1, porPagina: _porPagina);
      if (!mounted) return;
      setState(() {
        _pagina++;
        _clientes
            .addAll((r['clientes'] as List).cast<Map<String, dynamic>>());
      });
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _cargandoMas = false);
    }
  }

  Future<void> _abrirFormulario([Map<String, dynamic>? cliente]) async {
    final guardo = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ClienteFormScreen(cliente: cliente)),
    );
    if (guardo == true) _cargar();
  }

  Future<void> _eliminar(Map<String, dynamic> c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar cliente'),
        content: Text('¿Eliminar a "${c['nombre']}"? No se puede deshacer.'),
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
      await CatalogoService().eliminarCliente(c['id'] as String);
      if (!mounted) return;
      setState(() {
        _clientes.remove(c);
        _total--;
      });
      mostrarMensaje(context, 'Cliente eliminado');
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Clientes')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.person_add),
        label: const Text('Nuevo'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _buscar,
              onChanged: _alEscribir,
              decoration: const InputDecoration(
                hintText: 'Buscar por nombre, RNC o correo',
                prefixIcon: Icon(Icons.search),
              ),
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
    if (_clientes.isEmpty) {
      return Center(
        child: Text(
          _buscar.text.isEmpty
              ? 'Aún no tienes clientes.\nToca "Nuevo" para crear el primero.'
              : 'No hay clientes que coincidan con la búsqueda.',
          textAlign: TextAlign.center,
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _cargar,
      child: ListView.separated(
        padding: const EdgeInsets.only(bottom: 88), // espacio para el botón
        itemCount: _clientes.length + (_hayMas ? 1 : 0),
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (_, i) {

          if (i == _clientes.length) {
            return Padding(
              padding: const EdgeInsets.all(12),
              child: Center(
                child: _cargandoMas
                    ? const CircularProgressIndicator()
                    : OutlinedButton(
                        onPressed: _cargarMas,
                        child: Text(
                            'Cargar más (${_clientes.length} de $_total)'),
                      ),
              ),
            );
          }
          final c = _clientes[i];
          final detalle = [
            if (c['rnc'] != null) 'RNC ${c['rnc']}',
            if ((c['telefono'] ?? '').toString().isNotEmpty) c['telefono'],
          ].join(' · ');
          return ListTile(
            leading: CircleAvatar(
              child: Text((c['nombre'] ?? '?').toString().characters.first),
            ),
            title: Text((c['nombre'] ?? '').toString()),
            subtitle: Text(detalle.isEmpty ? 'Sin RNC' : detalle),
            onTap: () => _abrirFormulario(c),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Eliminar',
              onPressed: () => _eliminar(c),
            ),
          );
        },
      ),
    );
  }
}