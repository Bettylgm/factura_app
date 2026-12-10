import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/catalogo_service.dart';
import '../../widgets/ui.dart';


class SeleccionarClienteScreen extends StatefulWidget {
  const SeleccionarClienteScreen({super.key});

  @override
  State<SeleccionarClienteScreen> createState() =>
      _SeleccionarClienteScreenState();
}

class _SeleccionarClienteScreenState extends State<SeleccionarClienteScreen> {
  final _buscar = TextEditingController();
  Timer? _espera;
  List<Map<String, dynamic>> _clientes = [];
  bool _cargando = true;
  String? _error;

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
          .clientes(q: _buscar.text.trim(), porPagina: 50);
      if (!mounted) return;
      setState(() =>
      _clientes = (r['clientes'] as List).cast<Map<String, dynamic>>());
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Elegir cliente')),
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
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No hay clientes.\nPuedes volver y escribir el RNC a mano en la factura.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return ListView.separated(
      itemCount: _clientes.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final c = _clientes[i];
        return ListTile(
          leading: const CircleAvatar(child: Icon(Icons.business)),
          title: Text(c['nombre'] ?? ''),
          subtitle: Text(c['rnc'] != null ? 'RNC ${c['rnc']}' : 'Sin RNC'),
          onTap: () => Navigator.pop(context, c),
        );
      },
    );
  }
}

class SeleccionarProductoScreen extends StatefulWidget {
  const SeleccionarProductoScreen({super.key});

  @override
  State<SeleccionarProductoScreen> createState() =>
      _SeleccionarProductoScreenState();
}

class _SeleccionarProductoScreenState extends State<SeleccionarProductoScreen> {
  final _buscar = TextEditingController();
  Timer? _espera;
  List<Map<String, dynamic>> _productos = [];
  bool _cargando = true;
  String? _error;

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
          .productos(q: _buscar.text.trim(), porPagina: 50);
      if (!mounted) return;
      setState(() =>
      _productos = (r['productos'] as List).cast<Map<String, dynamic>>());
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Agregar producto')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _buscar,
              onChanged: _alEscribir,
              decoration: const InputDecoration(
                hintText: 'Buscar por nombre o código',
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
    if (_productos.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No hay productos.\nPuedes volver y agregar una línea manual.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return ListView.separated(
      itemCount: _productos.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final p = _productos[i];
        return ListTile(
          leading: const CircleAvatar(child: Icon(Icons.inventory_2)),
          title: Text(p['nombre'] ?? ''),
          subtitle: Text(
              '${rd(p['precio'] as num?)} + ITBIS ${p['tasa_itbis'] ?? 18}%'
                  '${p['tipo'] == 'servicio' ? ' · Servicio' : ''}'),
          onTap: () => Navigator.pop(context, p),
        );
      },
    );
  }
}