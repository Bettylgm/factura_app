import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../services/catalogo_service.dart';
import '../../services/facturas_service.dart';
import '../../services/ubicacion_service.dart';
import '../../widgets/ui.dart';
import 'resultado_factura_screen.dart';
import 'seleccionar_cliente_screen.dart';


class LineaFactura {
  final String? productoId;
  final String descripcion;
  final double precio;
  final int tasaItbis;
  final int bienServicio;
  double cantidad;

  LineaFactura({
    this.productoId,
    required this.descripcion,
    required this.precio,
    this.tasaItbis = 18,
    this.bienServicio = 1,
    this.cantidad = 1,
  });

  factory LineaFactura.desdeProducto(Map<String, dynamic> p) => LineaFactura(
        productoId: p['id'] as String,
        descripcion: (p['nombre'] ?? '') as String,
        precio: (p['precio'] as num?)?.toDouble() ?? 0,
        tasaItbis: (p['tasa_itbis'] as num?)?.toInt() ?? 18,
        bienServicio: (p['bien_servicio'] as num?)?.toInt() ?? 1,
      );


  Map<String, dynamic> aJson() => productoId != null
      ? {'producto_id': productoId, 'cantidad': cantidad}
      : {
          'descripcion': descripcion,
          'cantidad': cantidad,
          'precio_unitario': precio,
          'tasa_itbis': tasaItbis,
          'bien_servicio': bienServicio,
        };
}

class EmitirFacturaScreen extends StatefulWidget {
  const EmitirFacturaScreen({super.key});

  @override
  State<EmitirFacturaScreen> createState() => _EmitirFacturaScreenState();
}

class _EmitirFacturaScreenState extends State<EmitirFacturaScreen> {
  static const _formasPago = {
    1: 'Efectivo',
    2: 'Cheque / transferencia',
    3: 'Tarjeta de débito',
    4: 'Tarjeta de crédito',
  };

  String _tipo = '32';
  Map<String, dynamic>? _cliente; // elegido de "Mis clientes"
  final _rnc = TextEditingController(); // o escrito a mano
  final _razonSocial = TextEditingController();
  final List<LineaFactura> _lineas = [];
  int _formaPago = 1;

  Map<String, dynamic>? _calculo;
  String? _errorCalculo;
  bool _calculando = false;
  int _versionCalculo = 0;
  Timer? _esperaCalculo;


  bool _consultandoRnc = false;
  String? _paso;

  final String _uid = FacturasService.nuevoUid();

  @override
  void dispose() {
    _esperaCalculo?.cancel();
    _rnc.dispose();
    _razonSocial.dispose();
    super.dispose();
  }

  void _programarCalculo() {
    _esperaCalculo?.cancel();
    if (_lineas.isEmpty) {
      setState(() {
        _calculo = null;
        _errorCalculo = null;
        _calculando = false;
      });
      return;
    }
    setState(() => _calculando = true);
    _esperaCalculo = Timer(const Duration(milliseconds: 500), _recalcular);
  }

  Future<void> _recalcular() async {

    final version = ++_versionCalculo;
    setState(() {
      _calculando = true;
      _errorCalculo = null;
    });
    try {

      final rncManual = _soloDigitos(_rnc.text);
      final c = await FacturasService().calcular(
        tipoEcf: _tipo,
        items: _lineas.map((l) => l.aJson()).toList(),
        clienteId: _cliente?['id'] as String?,
        rncReceptor: _cliente == null &&
                rncManual.isNotEmpty &&
                Validar.rncOpcional(rncManual) == null
            ? rncManual
            : null,
      );
      if (!mounted || version != _versionCalculo) return;
      setState(() => _calculo = c);
    } catch (e) {
      if (!mounted || version != _versionCalculo) return;
      setState(() {
        _calculo = null;
        _errorCalculo = e.toString();
      });
    } finally {
      if (mounted && version == _versionCalculo) {
        setState(() => _calculando = false);
      }
    }
  }



  Future<void> _elegirCliente() async {
    final c = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => const SeleccionarClienteScreen()),
    );
    if (c == null) return;
    setState(() {
      _cliente = c;
      _rnc.clear();
      _razonSocial.clear();
    });
    _programarCalculo();
  }


  Future<void> _consultarRnc() async {
    final rnc = _soloDigitos(_rnc.text);
    final error = Validar.rncOpcional(rnc);
    if (rnc.isEmpty || error != null) {
      mostrarError(context, error ?? 'Escribe el RNC primero.');
      return;
    }
    setState(() => _consultandoRnc = true);
    try {
      final c = await CatalogoService().consultarRnc(rnc);
      if (!mounted) return;
      _razonSocial.text = (c['nombre'] ?? '').toString();
      mostrarMensaje(context, 'DGII: ${c['nombre']} · ${c['estado'] ?? ''}');
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _consultandoRnc = false);
    }
  }


  Future<void> _agregarProducto() async {
    final p = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => const SeleccionarProductoScreen()),
    );
    if (p == null) return;
    setState(() {

      final existente =
          _lineas.where((l) => l.productoId == p['id']).firstOrNull;
      if (existente != null) {
        existente.cantidad++;
      } else {
        _lineas.add(LineaFactura.desdeProducto(p));
      }
    });
    _programarCalculo();
  }

  Future<void> _agregarLineaManual() async {
    final linea = await showDialog<LineaFactura>(
      context: context,
      builder: (_) => const _DialogoLineaManual(),
    );
    if (linea == null) return;
    setState(() => _lineas.add(linea));
    _programarCalculo();
  }

  void _cambiarCantidad(LineaFactura l, int cambio) {
    final nueva = l.cantidad + cambio;
    if (nueva < 1) return;
    setState(() => l.cantidad = nueva);
    _programarCalculo();
  }

  void _quitar(LineaFactura l) {
    setState(() => _lineas.remove(l));
    _programarCalculo();
  }


  static String _soloDigitos(String s) => s.replaceAll(RegExp(r'[^0-9]'), '');

  String? _validar() {
    if (_lineas.isEmpty) return 'Agrega al menos un producto a la factura.';
    if (_calculando) return 'Espera a que terminen de calcularse los totales.';
    if (_calculo == null) {
      return 'No se pudieron calcular los totales. Revisa los productos.';
    }
    if (_tipo == '31') {
      if (_cliente != null) {
        final rnc = (_cliente!['rnc'] ?? '').toString();
        if (rnc.isEmpty) {
          return 'El cliente elegido no tiene RNC. La factura 31 lo exige.';
        }
      } else {
        final rnc = _soloDigitos(_rnc.text);
        if (rnc.isEmpty || Validar.rncOpcional(rnc) != null) {
          return 'La factura 31 exige un RNC válido (9 dígitos) o cédula (11).';
        }
        if (_razonSocial.text.trim().isEmpty) {
          return 'La factura 31 exige la razón social del cliente.';
        }
      }
    }

    if (_calculo!['valida_para_emitir'] == false) {
      final avisos = (_calculo!['avisos'] as List? ?? []).join('\n');
      return avisos.isEmpty ? 'La factura no es válida para emitir.' : avisos;
    }
    return null;
  }

  Future<bool?> _confirmar(Position pos) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Emitir factura?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tipo $_tipo · Total ${rd(_calculo?['total'] as num?)}'),
            const SizedBox(height: 8),
            Text(
                'Ubicación: ${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}'),
            const SizedBox(height: 12),
            const Text(
              'Se enviará a la DGII (TesteCF). Es un documento real y no se puede deshacer.',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Emitir')),
        ],
      ),
    );
  }

  Future<void> _emitir() async {
    final problema = _validar();
    if (problema != null) {
      mostrarError(context, problema);
      return;
    }

    setState(() => _paso = 'Obteniendo ubicación GPS…');
    try {

      final pos = await UbicacionService.actual();
      if (!mounted) return;

      final ok = await _confirmar(pos);
      if (ok != true || !mounted) return;

      setState(() => _paso = 'Enviando a la DGII…');
      final rncManual = _soloDigitos(_rnc.text);
      final razonManual = _razonSocial.text.trim();
      final factura = await FacturasService().emitir(
        tipoEcf: _tipo,
        items: _lineas.map((l) => l.aJson()).toList(),
        latitud: pos.latitude,
        longitud: pos.longitude,
        uid: _uid,
        formaPago: _formaPago,
        clienteId: _cliente?['id'] as String?,
        rncReceptor: _cliente == null && rncManual.isNotEmpty ? rncManual : null,
        razonSocialReceptor:
            _cliente == null && razonManual.isNotEmpty ? razonManual : null,
      );
      if (!mounted) return;


      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (_) => ResultadoFacturaScreen(factura: factura)),
      );
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _paso = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final emitiendo = _paso != null;
    final tema = Theme.of(context);

    return PopScope(
      canPop: !emitiendo,
      child: Scaffold(
        appBar: AppBar(title: const Text('Emitir factura')),
        body: AbsorbPointer(
          absorbing: emitiendo,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              _titulo('1. Tipo de factura'),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: '32', label: Text('32 · Consumo')),
                  ButtonSegment(value: '31', label: Text('31 · Crédito fiscal')),
                ],
                selected: {_tipo},
                onSelectionChanged: (s) {
                  setState(() => _tipo = s.first);
                  _programarCalculo();
                },
              ),
              const SizedBox(height: 4),
              Text(
                _tipo == '31'
                    ? 'Para empresas: exige RNC y razón social del cliente.'
                    : 'Para consumidor final: el cliente es opcional.',
                style: tema.textTheme.bodySmall,
              ),
              _titulo(_tipo == '31'
                  ? '2. Cliente (obligatorio)'
                  : '2. Cliente (opcional)'),
              _seccionCliente(),
              _titulo('3. Productos'),
              _seccionLineas(),
              _titulo('4. Forma de pago'),
              DropdownButtonFormField<int>(
                initialValue: _formaPago,
                items: [
                  for (final f in _formasPago.entries)
                    DropdownMenuItem(value: f.key, child: Text(f.value)),
                ],
                onChanged: (v) => setState(() => _formaPago = v ?? 1),
              ),
              _titulo('5. Totales'),
              _seccionTotales(),
              const SizedBox(height: 24),
              BotonCarga(
                  texto: 'Emitir factura',
                  cargando: emitiendo,
                  onPressed: _emitir),
              const SizedBox(height: 8),
              Text(
                _paso ?? '📍 Se usará la ubicación GPS real del teléfono.',
                textAlign: TextAlign.center,
                style: tema.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _titulo(String texto) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Text(texto, style: Theme.of(context).textTheme.titleMedium),
      );

  Widget _seccionCliente() {
    final c = _cliente;
    if (c != null) {
      return Card(
        child: ListTile(
          leading: const Icon(Icons.business),
          title: Text((c['nombre'] ?? '').toString()),
          subtitle: Text(c['rnc'] != null ? 'RNC ${c['rnc']}' : 'Sin RNC'),
          trailing: IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Quitar cliente',
            onPressed: () {
              setState(() => _cliente = null);
              _programarCalculo();
            },
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: _elegirCliente,
          icon: const Icon(Icons.people),
          label: const Text('Elegir de mis clientes'),
        ),
        const SizedBox(height: 12),
        Text('o escríbelo a mano:',
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 8),
        TextField(
          controller: _rnc,
          keyboardType: TextInputType.number,
          onChanged: (_) => _programarCalculo(), // recalcula con el RNC
          decoration: InputDecoration(
            labelText: 'RNC o cédula',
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
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _razonSocial,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(labelText: 'Razón social'),
        ),
      ],
    );
  }

  static String _cantidadTexto(double c) =>
      c == c.roundToDouble() ? c.toInt().toString() : c.toString();

  Widget _seccionLineas() {
    final tema = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_lineas.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('Aún no hay productos en la factura.'),
          ),
        for (final l in _lineas)
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.descripcion,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        Text('${rd(l.precio)} c/u · ITBIS ${l.tasaItbis}%',
                            style: tema.textTheme.bodySmall),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: () => _cambiarCantidad(l, -1),
                  ),
                  Text(_cantidadTexto(l.cantidad),
                      style: tema.textTheme.titleMedium),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: () => _cambiarCantidad(l, 1),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Quitar',
                    onPressed: () => _quitar(l),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _agregarProducto,
                icon: const Icon(Icons.add),
                label: const Text('Del catálogo'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _agregarLineaManual,
                icon: const Icon(Icons.edit),
                label: const Text('Línea manual'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  static num _n(Object? v) => (v as num?) ?? 0;

  Widget _seccionTotales() {
    if (_lineas.isEmpty) {
      return const Text('Agrega productos para ver los totales.');
    }
    if (_calculando) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_errorCalculo != null) {
      return Card(
        child: ListTile(
          leading: const Icon(Icons.error_outline),
          title: Text(_errorCalculo!),
          trailing: IconButton(
              icon: const Icon(Icons.refresh), onPressed: _programarCalculo),
        ),
      );
    }
    final c = _calculo ?? {};
    final avisos = (c['avisos'] as List? ?? []).map((a) => a.toString());
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _filaTotal('Subtotal', c['subtotal']),
            if (_n(c['descuentos']) > 0)
              _filaTotal('Descuentos', c['descuentos']),
            if (_n(c['itbis_18']) > 0) _filaTotal('ITBIS 18%', c['itbis_18']),
            if (_n(c['itbis_16']) > 0) _filaTotal('ITBIS 16%', c['itbis_16']),
            const Divider(),
            _filaTotal('TOTAL', c['total'], fuerte: true),
            for (final a in avisos)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.warning_amber,
                        size: 18, color: Colors.orange),
                    const SizedBox(width: 6),
                    Expanded(child: Text(a)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _filaTotal(String etiqueta, Object? valor, {bool fuerte = false}) {
    final estilo = fuerte
        ? Theme.of(context)
            .textTheme
            .titleLarge
            ?.copyWith(fontWeight: FontWeight.bold)
        : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(etiqueta, style: estilo),
          Text(rd(valor as num?), style: estilo),
        ],
      ),
    );
  }
}
class _DialogoLineaManual extends StatefulWidget {
  const _DialogoLineaManual();

  @override
  State<_DialogoLineaManual> createState() => _DialogoLineaManualState();
}

class _DialogoLineaManualState extends State<_DialogoLineaManual> {
  final _form = GlobalKey<FormState>();
  final _descripcion = TextEditingController();
  final _precio = TextEditingController();
  final _cantidad = TextEditingController(text: '1');
  int _tasa = 18;
  bool _servicio = false;

  @override
  void dispose() {
    _descripcion.dispose();
    _precio.dispose();
    _cantidad.dispose();
    super.dispose();
  }

  static double? _numero(String? v) =>
      double.tryParse((v ?? '').replaceAll(',', '').trim());

  static String? _positivo(String? v) {
    final n = _numero(v);
    return (n == null || n <= 0) ? 'Escribe un número mayor que 0' : null;
  }

  void _agregar() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      LineaFactura(
        descripcion: _descripcion.text.trim(),
        precio: _numero(_precio.text)!,
        cantidad: _numero(_cantidad.text)!,
        tasaItbis: _tasa,
        bienServicio: _servicio ? 2 : 1,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Línea manual'),
      content: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _descripcion,
                maxLength: 80,
                decoration: const InputDecoration(labelText: 'Descripción'),
                validator: (v) => Validar.requerido(v, 'La descripción'),
              ),
              TextFormField(
                controller: _precio,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                    labelText: 'Precio unitario (sin ITBIS)'),
                validator: _positivo,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _cantidad,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Cantidad'),
                validator: _positivo,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: _tasa,
                decoration: const InputDecoration(labelText: 'ITBIS'),
                items: const [
                  DropdownMenuItem(value: 18, child: Text('18%')),
                  DropdownMenuItem(value: 16, child: Text('16%')),
                  DropdownMenuItem(value: 0, child: Text('Exento (0%)')),
                ],
                onChanged: (v) => setState(() => _tasa = v ?? 18),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Es un servicio'),
                value: _servicio,
                onChanged: (v) => setState(() => _servicio = v),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar')),
        FilledButton(onPressed: _agregar, child: const Text('Agregar')),
      ],
    );
  }
}