import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../widgets/ui.dart';

class CambiarClaveScreen extends StatefulWidget {
  final bool forzado;
  const CambiarClaveScreen({super.key, this.forzado = false});

  @override
  State<CambiarClaveScreen> createState() => _CambiarClaveScreenState();
}

class _CambiarClaveScreenState extends State<CambiarClaveScreen> {
  final _form = GlobalKey<FormState>();
  final _actual = TextEditingController();
  final _nueva = TextEditingController();
  final _confirmar = TextEditingController();
  bool _cargando = false;

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _cargando = true);
    try {
      await AuthService().cambiarClave(
        actual: widget.forzado ? null : _actual.text,
        nueva: _nueva.text,
      );
      if (!mounted) return;
      mostrarMensaje(context, 'Clave actualizada');
      if (widget.forzado) {
        Navigator.of(context).pushNamedAndRemoveUntil('/home', (_) => false);
      } else {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !widget.forzado,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Cambiar clave'),
          automaticallyImplyLeading: !widget.forzado,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(
              children: [
                if (widget.forzado)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 16),
                    child: Text(
                        'Entraste con una clave temporal. Crea una clave nueva para continuar.'),
                  )
                else ...[
                  TextFormField(
                    controller: _actual,
                    obscureText: true,
                    decoration:
                    const InputDecoration(labelText: 'Clave actual'),
                    validator: (v) => Validar.requerido(v, 'La clave actual'),
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _nueva,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Clave nueva'),
                  validator: Validar.clave,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _confirmar,
                  obscureText: true,
                  decoration:
                  const InputDecoration(labelText: 'Confirmar clave nueva'),
                  validator: (v) =>
                  v != _nueva.text ? 'Las claves no coinciden' : null,
                ),
                const SizedBox(height: 24),
                BotonCarga(
                    texto: 'Guardar', cargando: _cargando, onPressed: _guardar),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
