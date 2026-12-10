import 'package:geolocator/geolocator.dart';


class UbicacionException implements Exception {
  final String mensaje;
  UbicacionException(this.mensaje);

  @override
  String toString() => mensaje;
}


class UbicacionService {
  static Future<Position> actual() async {

    if (!await Geolocator.isLocationServiceEnabled()) {
      throw UbicacionException(
          'Activa la ubicación (GPS) del teléfono para emitir la factura.');
    }

    var permiso = await Geolocator.checkPermission();
    if (permiso == LocationPermission.denied) {
      permiso = await Geolocator.requestPermission();
    }
    if (permiso == LocationPermission.denied) {
      throw UbicacionException(
          'Sin permiso de ubicación no se puede emitir: la factura debe llevar dónde se emitió.');
    }
    if (permiso == LocationPermission.deniedForever) {
      throw UbicacionException(
          'El permiso de ubicación está bloqueado. Actívalo en Ajustes > Aplicaciones > factura_app > Permisos.');
    }


    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
    } catch (_) {
      throw UbicacionException(
          'No se pudo obtener la ubicación. Sal a un lugar abierto o revisa el GPS e intenta de nuevo.');
    }
  }
}