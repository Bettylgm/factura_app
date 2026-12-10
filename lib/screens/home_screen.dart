import 'package:flutter/material.dart';

import '../core/session.dart';
import '../services/auth_service.dart';
import '../services/facturas_service.dart';
import '../widgets/ui.dart';
import 'auth/cambiar_clave_screen.dart';
import 'clientes/clientes_screen.dart';
import 'facturas/emitir_factura_screen.dart';
import 'productos/productos_screen.dart';
import 'facturas/verificar_qr_screen.dart';
import 'perfil/perfil_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _Modulo {
  final String titulo;
  final IconData icono;
  final WidgetBuilder? pantalla;
  const _Modulo(this.titulo, this.icono, [this.pantalla]);
}

class _HomeScreenState extends State<HomeScreen> {

  final _modulos = <_Modulo>[
    _Modulo('Emitir factura', Icons.add_card,
        (_) => const EmitirFacturaScreen()),
    _Modulo('Mis facturas', Icons.receipt_long),
    _Modulo('Clientes', Icons.people,(_) => const ClientesScreen()),
    _Modulo('Productos', Icons.inventory_2,
            (_) => const ProductosScreen()),
    _Modulo('Verificar QR', Icons.qr_code_scanner,
            (_) => const VerificarQrScreen()),
  ];


  Map<String, dynamic>? _stats;
  String? _errorStats;
  bool _cargandoStats = true;

  @override
  void initState() {
    super.initState();

    AuthService().yo().catchError((_) => <String, dynamic>{});
    _cargarStats();
  }

  Future<void> _cargarStats() async {
    setState(() {
      _cargandoStats = true;
      _errorStats = null;
    });
    try {
      final s = await FacturasService().estadisticas();
      if (mounted) setState(() => _stats = s);
    } catch (e) {
      if (mounted) setState(() => _errorStats = e.toString());
    } finally {
      if (mounted) setState(() => _cargandoStats = false);
    }
  }

  Widget _dashboard(BuildContext context) {
    if (_cargandoStats) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_errorStats != null) {
      return Card(
        child: ListTile(
          leading: const Icon(Icons.error_outline),
          title: Text(_errorStats!),
          trailing: IconButton(
              icon: const Icon(Icons.refresh), onPressed: _cargarStats),
        ),
      );
    }
    final resumen = (_stats?['resumen'] as Map?) ?? {};
    final porTipo = ((_stats?['por_tipo'] as List?) ?? [])
        .cast<Map>()
        .where((t) => ((t['total'] as num?) ?? 0) > 0)
        .toList();
    final maxTotal = porTipo.fold<double>(0, (m, t) {
      final total = (t['total'] as num).toDouble();
      return total > m ? total : m;
    });
    final tema = Theme.of(context);

    Widget tarjeta(String titulo, String valor, IconData icono) => Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icono, color: tema.colorScheme.primary),
                  const SizedBox(height: 6),
                  Text(titulo, style: tema.textTheme.labelMedium),
                  FittedBox(
                    child: Text(valor,
                        style: tema.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [
          tarjeta('Total facturado', rd(resumen['total'] as num?),
              Icons.payments),
          tarjeta('ITBIS', rd(resumen['itbis'] as num?), Icons.percent),
          tarjeta('Facturas', '${resumen['facturas'] ?? 0}',
              Icons.receipt_long),
        ]),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Facturado por tipo', style: tema.textTheme.titleSmall),
                const SizedBox(height: 12),
                if (porTipo.isEmpty)
                  const Text('Aún no hay facturas emitidas.')
                else
                  for (final t in porTipo)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              '${t['tipo_ecf']} · ${t['nombre']} (${t['cantidad']})  ${rd(t['total'] as num?)}'),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: maxTotal == 0
                                  ? 0
                                  : (t['total'] as num).toDouble() / maxTotal,
                              minHeight: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _cerrarSesion() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Seguro que quieres salir?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Salir')),
        ],
      ),
    );
    if (ok != true) return;
    await AuthService().logout();
    if (mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
    }
  }

  Future<void> _abrir(_Modulo m) async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: m.pantalla ??
          (_) => Scaffold(
                appBar: AppBar(title: Text(m.titulo)),
                body: const Center(child: Text('')),
              ),
    ));
    if (mounted) _cargarStats();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Session.instance,
      builder: (context, _) {
        final s = Session.instance;
        final foto = s.usuario?['foto_url'] as String?;
        return Scaffold(
          appBar: AppBar(title: const Text('Facturación')),
          drawer: Drawer(
            child: ListView(
              children: [
                UserAccountsDrawerHeader(
                  accountName: Text(s.nombreCompleto),
                  accountEmail: Text(s.usuario?['correo'] ?? ''),
                  currentAccountPicture: CircleAvatar(
                    backgroundImage: foto != null ? NetworkImage(foto) : null,
                    child: foto == null ? const Icon(Icons.person) : null,
                  ),
                ),

                ListTile(
                  leading: const Icon(Icons.account_circle),
                  title: const Text('Mi perfil'),
                  onTap: () {
                    Navigator.pop(context); // cierra el menú lateral
                    Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const PerfilScreen()));
                  },
                ),                ListTile(
                  leading: const Icon(Icons.password),
                  title: const Text('Cambiar clave'),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const CambiarClaveScreen())),
                ),
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text('Cerrar sesión'),
                  onTap: _cerrarSesion,
                ),
              ],
            ),
          ),
          body: RefreshIndicator(
            onRefresh: _cargarStats,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _dashboard(context),
                const SizedBox(height: 8),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  children: [
                    for (final m in _modulos)
                      Card(
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _abrir(m),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(m.icono,
                                  size: 40,
                                  color: Theme.of(context).colorScheme.primary),
                              const SizedBox(height: 8),
                              Text(m.titulo, textAlign: TextAlign.center),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}