import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/session.dart';
import '../../services/auth_service.dart';
import '../../widgets/ui.dart';
import '../auth/cambiar_clave_screen.dart';

class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  final _picker = ImagePicker();
  bool _subiendo = false;

  Future<void> _cambiarFoto(ImageSource origen) async {
    try {
      final foto = await _picker.pickImage(
        source: origen,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
        preferredCameraDevice: CameraDevice.front,
      );
      if (foto == null) return;
      setState(() => _subiendo = true);
      await AuthService().subirFoto(foto.path);
      if (mounted) mostrarMensaje(context, 'Foto actualizada');
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _subiendo = false);
    }
  }

  Future<void> _quitarFoto() async {
    setState(() => _subiendo = true);
    try {
      await AuthService().eliminarFoto();
      if (mounted) mostrarMensaje(context, 'Foto eliminada');
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _subiendo = false);
    }
  }

  void _opcionesFoto(bool tieneFoto) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Tomar foto'),
              onTap: () {
                Navigator.pop(ctx);
                _cambiarFoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Elegir de la galería'),
              onTap: () {
                Navigator.pop(ctx);
                _cambiarFoto(ImageSource.gallery);
              },
            ),
            if (tieneFoto)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('Quitar foto'),
                onTap: () {
                  Navigator.pop(ctx);
                  _quitarFoto();
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Session.instance,
      builder: (context, _) {
        final s = Session.instance;
        final foto = s.usuario?['foto_url'] as String?;
        final tema = Theme.of(context);
        return Scaffold(
          appBar: AppBar(title: const Text('Mi perfil')),
          body: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircleAvatar(
                      radius: 64,
                      backgroundImage:
                      foto != null ? NetworkImage(foto) : null,
                      child: foto == null
                          ? const Icon(Icons.person, size: 64)
                          : null,
                    ),
                    if (_subiendo)
                      const SizedBox(
                          width: 128,
                          height: 128,
                          child: CircularProgressIndicator(strokeWidth: 4)),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: IconButton.filled(
                        icon: const Icon(Icons.photo_camera),
                        tooltip: 'Cambiar foto',
                        onPressed:
                        _subiendo ? null : () => _opcionesFoto(foto != null),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(s.nombreCompleto,
                  textAlign: TextAlign.center,
                  style: tema.textTheme.headlineSmall),
              Text((s.usuario?['correo'] ?? '').toString(),
                  textAlign: TextAlign.center,
                  style: tema.textTheme.bodyMedium),
              const SizedBox(height: 32),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.badge),
                      title: const Text('Matrícula'),
                      trailing:
                      Text((s.usuario?['matricula'] ?? '—').toString()),
                    ),
                    ListTile(
                      leading: const Icon(Icons.password),
                      title: const Text('Cambiar clave'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const CambiarClaveScreen()),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}