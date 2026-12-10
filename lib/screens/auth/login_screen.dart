import 'package:flutter/material.dart';

import '../../core/config.dart';
import '../../services/auth_service.dart';
import '../../widgets/ui.dart';
import 'cambiar_clave_screen.dart';

class LoginScreen extends StatefulWidget {

  final String? correoInicial;
  const LoginScreen({super.key, this.correoInicial});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  late final _correo = TextEditingController(text: widget.correoInicial);
  final _clave = TextEditingController();
  bool _cargando = false;
  bool _verClave = false;

  Future<void> _entrar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _cargando = true);
    try {
      final debeCambiar = await AuthService().login(_correo.text, _clave.text);
      if (!mounted) return;
      if (debeCambiar) {
        // Entró con clave temporal: se le OBLIGA a cambiarla.
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
              builder: (_) => const CambiarClaveScreen(forzado: true)),
              (_) => false,
        );
      } else {
        Navigator.of(context).pushReplacementNamed('/home');
      }
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.receipt_long,
                      size: 72, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(height: 12),
                  Text('Facturación Electrónica',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall),
                  if (AppConfig.matricula == '99999999')
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        '⚠️ Usando matrícula demo: no cuenta para la nota',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.orange),
                      ),
                    ),
                  const SizedBox(height: 32),
                  TextFormField(
                    controller: _correo,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                        labelText: 'Correo', prefixIcon: Icon(Icons.email)),
                    validator: Validar.correo,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _clave,
                    obscureText: !_verClave,
                    decoration: InputDecoration(
                      labelText: 'Clave',
                      prefixIcon: const Icon(Icons.lock),
                      suffixIcon: IconButton(
                        icon: Icon(
                            _verClave ? Icons.visibility_off : Icons.visibility),
                        onPressed: () =>
                            setState(() => _verClave = !_verClave),
                      ),
                    ),
                    validator: (v) => Validar.requerido(v, 'La clave'),
                    onFieldSubmitted: (_) => _entrar(),
                  ),
                  const SizedBox(height: 24),
                  BotonCarga(
                      texto: 'Iniciar sesión',
                      cargando: _cargando,
                      onPressed: _entrar),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () =>
                        Navigator.of(context).pushNamed('/recuperar'),
                    child: const Text('¿Olvidaste tu clave?'),
                  ),
                  TextButton(
                    onPressed: () =>
                        Navigator.of(context).pushNamed('/registro'),
                    child: const Text('Crear cuenta'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}