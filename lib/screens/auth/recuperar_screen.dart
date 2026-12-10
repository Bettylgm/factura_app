import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/auth_service.dart';
import '../../widgets/ui.dart';
import 'login_screen.dart';


class RecuperarScreen extends StatefulWidget {
  const RecuperarScreen({super.key});

  @override
  State<RecuperarScreen> createState() => _RecuperarScreenState();
}

class _RecuperarScreenState extends State<RecuperarScreen> {
  final _form = GlobalKey<FormState>();
  final _correo = TextEditingController();
  bool _cargando = false;

  Future<void> _recuperar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _cargando = true);
    try {
      final temporal = await AuthService().recuperarClave(_correo.text);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Clave temporal'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                  'Usa esta clave para entrar. Vence en 1 hora y solo sirve una vez. '
                      'Después tendrás que crear una clave nueva.'),
              const SizedBox(height: 16),
              SelectableText(temporal,
                  style: Theme.of(ctx).textTheme.headlineMedium),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: temporal));
                mostrarMensaje(context, 'Clave copiada');
              },
              child: const Text('Copiar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Ir al login'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
            builder: (_) => LoginScreen(correoInicial: _correo.text.trim())),
            (_) => false,
      );
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recuperar clave')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _form,
          child: Column(
            children: [
              const Text('Escribe el correo de tu cuenta.'),
              const SizedBox(height: 16),
              TextFormField(
                controller: _correo,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Correo'),
                validator: Validar.correo,
              ),
              const SizedBox(height: 24),
              BotonCarga(
                  texto: 'Generar clave temporal',
                  cargando: _cargando,
                  onPressed: _recuperar),
            ],
          ),
        ),
      ),
    );
  }
}