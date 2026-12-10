import 'package:flutter/material.dart';

import '../../services/catalogo_service.dart';
import '../../widgets/ui.dart';

/// Formulario para CREAR (producto == null) o EDITAR un producto o servicio.
/// Al guardar, se cierra devolviendo `true` para que la lista se recargue.
class ProductoFormScreen extends StatefulWidget {
  final Map<String, dynamic>? producto;
  const ProductoFormScreen({super.key, this.producto});

  @override
  State<ProductoFormScreen> createState() => _ProductoFormScreenState();
}

class _ProductoFormScreenState extends State<ProductoFormScreen> {
  final _form = GlobalKey<FormState>();

  Map<String, dynamic> get _original => widget.producto ?? {};
  bool get _editando => widget.producto != null;

  // Campos de texto (la llave es el nombre del campo en el API).
  late final Map<String, TextEditingController> _textos = {
    for (final k in ['nombre', 'codigo', 'descripcion', 'categoria'])
      k: TextEditingController(text: (_original[k] ?? '').toString()),
  };
  late final _precio = TextEditingController(
      text: _original['precio'] != null ? '${_original['precio']}' : '');

  // Campos que no son texto.
  late int _tasaItbis = (_original['tasa_itbis'] as num?)?.toInt() ?? 18;
  late int _bienServicio = (_original['bien_servicio'] as num?)?.toInt() ?? 1;
  late bool _activo = _original['activo'] != false;

  bool _guardando = false;

  @override
  void dispose() {
    for (final c in _textos.values) {
      c.dispose();
    }
    _precio.dispose();
    super.dispose();
  }

  static double? _numero(String v) =>
      double.tryParse(v.replaceAll(',', '').trim());

  /// Precio con ITBIS, solo para mostrarlo mientras se escribe.
  double get _precioConItbis =>
      (_numero(_precio.text) ?? 0) * (1 + _tasaItbis / 100);

  /// Lo que se envía al API.
  /// - Crear: todo lo que tenga valor.
  /// - Editar: solo lo que CAMBIÓ (PUT es parcial); un texto vaciado va como "".
  Map<String, dynamic> _datos() {
    final actuales = <String, dynamic>{
      for (final e in _textos.entries) e.key: e.value.text.trim(),
      'precio': _numero(_precio.text),
      'tasa_itbis': _tasaItbis,
      'bien_servicio': _bienServicio,
      'activo': _activo,
    };
    final datos = <String, dynamic>{};
    actuales.forEach((campo, valor) {
      if (_editando) {
        final antes = _original[campo];
        final cambio = valor is String
            ? valor != (antes ?? '').toString()
            : valor is double
            ? valor != (antes as num?)?.toDouble()
            : valor != antes;
        if (cambio) datos[campo] = valor;
      } else if (valor is! String || valor.isNotEmpty) {
        datos[campo] = valor;
      }
    });
    return datos;
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    final datos = _datos();
    if (_editando && datos.isEmpty) {
      Navigator.pop(context, false); // no cambió nada
      return;
    }
    setState(() => _guardando = true);
    try {
      final servicio = CatalogoService();
      if (_editando) {
        await servicio.editarProducto(_original['id'] as String, datos);
      } else {
        await servicio.crearProducto(datos);
      }
      if (!mounted) return;
      mostrarMensaje(
          context, _editando ? 'Producto actualizado' : 'Producto creado');
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
          title: Text(_editando ? 'Editar producto' : 'Nuevo producto')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Producto (bien) o servicio: el API lo pide como 1 o 2.
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(
                    value: 1,
                    icon: Icon(Icons.inventory_2),
                    label: Text('Producto')),
                ButtonSegment(
                    value: 2,
                    icon: Icon(Icons.handyman),
                    label: Text('Servicio')),
              ],
              selected: {_bienServicio},
              onSelectionChanged: (s) =>
                  setState(() => _bienServicio = s.first),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _textos['nombre'],
              maxLength: 80,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nombre *',
                helperText: 'Es el texto que sale en la factura',
              ),
              validator: (v) => Validar.requerido(v, 'El nombre'),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _precio,
              keyboardType:
              const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                  labelText: 'Precio sin ITBIS *', prefixText: 'RD\$ '),
              onChanged: (_) => setState(() {}), // actualiza el precio final
              validator: (v) {
                final n = _numero(v ?? '');
                return (n == null || n <= 0)
                    ? 'Escribe un precio mayor que 0'
                    : null;
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              value: _tasaItbis,
              decoration: const InputDecoration(labelText: 'ITBIS'),
              items: const [
                DropdownMenuItem(value: 18, child: Text('18%')),
                DropdownMenuItem(value: 16, child: Text('16%')),
                DropdownMenuItem(value: 0, child: Text('Exento (0%)')),
              ],
              onChanged: (v) => setState(() => _tasaItbis = v ?? 18),
            ),
            const SizedBox(height: 4),
            Text('Precio con ITBIS: ${rd(_precioConItbis)}',
                style: tema.textTheme.bodySmall),
            const SizedBox(height: 12),
            TextFormField(
              controller: _textos['codigo'],
              decoration: const InputDecoration(
                  labelText: 'Código (opcional)', hintText: 'MOU-001'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _textos['categoria'],
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                  labelText: 'Categoría (opcional)', hintText: 'Tecnología'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _textos['descripcion'],
              maxLines: 3,
              decoration:
              const InputDecoration(labelText: 'Descripción (opcional)'),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Activo'),
              subtitle: const Text('Los inactivos no se venden'),
              value: _activo,
              onChanged: (v) => setState(() => _activo = v),
            ),
            const SizedBox(height: 16),
            BotonCarga(
              texto: _editando ? 'Guardar cambios' : 'Crear producto',
              cargando: _guardando,
              onPressed: _guardar,
            ),
          ],
        ),
      ),
    );
  }
}