import 'package:flutter/material.dart';

import '../../services/catalogo_service.dart';
import '../../widgets/ui.dart';

class ClienteFormScreen extends StatefulWidget {
  final Map<String, dynamic>? cliente;
  const ClienteFormScreen({super.key, this.cliente});

  @override
  State<ClienteFormScreen> createState() => _ClienteFormScreenState();
}

class _ClienteFormScreenState extends State<ClienteFormScreen> {
  final _form = GlobalKey<FormState>();


  late final Map<String, TextEditingController> _campos = {
    for (final k in [
      'rnc',
      'nombre',
      'nombre_comercial',
      'telefono',
      'correo',
      'direccion',
      'notas',
    ])
      k: TextEditingController(
          text: (widget.cliente?[k] ?? '').toString()),
  };

  bool _guardando = false;
  bool _consultandoRnc = false;

  bool get _editando => widget.cliente != null;

  @override
  void dispose() {
    for (final c in _campos.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _consultarRnc() async {
    final rnc = _campos['rnc']!.text.replaceAll(RegExp(r'[^0-9]'), '');
    final error = Validar.rncOpcional(rnc);
    if (rnc.isEmpty || error != null) {
      mostrarError(context, error ?? 'Escribe el RNC primero.');
      return;
    }
    setState(() => _consultandoRnc = true);
    try {
      final c = await CatalogoService().consultarRnc(rnc);
      if (!mounted) return;
      _campos['rnc']!.text = rnc;
      _campos['nombre']!.text = (c['nombre'] ?? '').toString();
      _campos['nombre_comercial']!.text =
          (c['nombre_comercial'] ?? '').toString();
      mostrarMensaje(
          context, 'Encontrado en la DGII · Estado: ${c['estado'] ?? '—'}');
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _consultandoRnc = false);
    }
  }

  Map<String, dynamic> _datos() {
    final datos = <String, dynamic>{};
    _campos.forEach((campo, controlador) {
      var valor = controlador.text.trim();
      if (campo == 'rnc') valor = valor.replaceAll(RegExp(r'[^0-9]'), '');
      if (_editando) {
        final antes = (widget.cliente![campo] ?? '').toString();
        if (valor != antes) datos[campo] = valor;
      } else if (valor.isNotEmpty) {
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
        await servicio.editarCliente(widget.cliente!['id'] as String, datos);
      } else {
        await servicio.crearCliente(datos);
      }
      if (!mounted) return;
      mostrarMensaje(context, _editando ? 'Cliente actualizado' : 'Cliente creado');
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(_editando ? 'Editar cliente' : 'Nuevo cliente')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _campos['rnc'],
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'RNC o cédula (opcional)',
                helperText: 'Toca la lupa para buscarlo en la DGII',
                suffixIcon: _consultandoRnc
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2)),
                      )
                    : IconButton(
                        icon: const Icon(Icons.travel_explore),
                        tooltip: 'Consultar en la DGII',
                        onPressed: _consultarRnc,
                      ),
              ),
              validator: Validar.rncOpcional,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _campos['nombre'],
              textCapitalization: TextCapitalization.words,
              decoration:
                  const InputDecoration(labelText: 'Nombre o razón social *'),
              validator: (v) => Validar.requerido(v, 'El nombre'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _campos['nombre_comercial'],
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nombre comercial'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _campos['telefono'],
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                  labelText: 'Teléfono', hintText: '809-555-1234'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _campos['correo'],
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Correo'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? null : Validar.correo(v),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _campos['direccion'],
              decoration: const InputDecoration(labelText: 'Dirección'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _campos['notas'],
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Notas'),
            ),
            const SizedBox(height: 24),
            BotonCarga(
              texto: _editando ? 'Guardar cambios' : 'Crear cliente',
              cargando: _guardando,
              onPressed: _guardar,
            ),
          ],
        ),
      ),
    );
  }
}