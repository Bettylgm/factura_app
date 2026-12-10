import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../widgets/ui.dart';

class RegistroScreen extends StatefulWidget {
  const RegistroScreen({super.key});

  @override
  State<RegistroScreen> createState() => _RegistroScreenState();
}

class _RegistroScreenState extends State<RegistroScreen> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _apellido = TextEditingController();
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  final _confirmar = TextEditingController();
  bool _cargando = false;

  Future<void> _registrar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _cargando = true);
    try {
      await AuthService().registrar(
        correo: _correo.text,
        nombre: _nombre.text,
        apellido: _apellido.text,
        clave: _clave.text,
      );
      if (!mounted) return;
      mostrarMensaje(context, 'Cuenta creada. Ya puedes iniciar sesión.');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Crear cuenta')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _form,
          child: Column(
            children: [
              TextFormField(
                controller: _nombre,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nombre'),
                validator: (v) => Validar.requerido(v, 'El nombre'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _apellido,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Apellido'),
                validator: (v) => Validar.requerido(v, 'El apellido'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _correo,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Correo'),
                validator: Validar.correo,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _clave,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Clave'),
                validator: Validar.clave,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _confirmar,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Confirmar clave'),
                validator: (v) =>
                v != _clave.text ? 'Las claves no coinciden' : null,
              ),
              const SizedBox(height: 24),
              BotonCarga(
                  texto: 'Registrarme',
                  cargando: _cargando,
                  onPressed: _registrar),
            ],
          ),
        ),
      ),
    );
  }
}