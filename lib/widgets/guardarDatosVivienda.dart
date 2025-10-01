import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';

class guardarDatosVivienda{

  Future<void> guardarDatosDeVivienda(Map<String, dynamic> data) async{
    final datosVivienda = await SharedPreferences.getInstance();
    await datosVivienda.setInt('idVivienda', data['id']);
    await datosVivienda.setInt('nroVivienda', data['nro_vivienda']);
    await datosVivienda.setDouble('precioAlquiler', data['precio_alquiler']?.toDouble() ?? 0.0);
    await datosVivienda.setDouble('precioAnticretico', data['precio_anticretico']?.toDouble() ?? 0.0);
    await datosVivienda.setDouble('superficie', data['superficie']?.toDouble() ?? 0.0);
    await datosVivienda.setBool('estado', data['estado'] ?? false);

    // *** LA CORRECCIÓN ESTÁ AQUÍ ***
    String fotoUrl = data['foto'] ?? '';
    // Si la URL recibida no está vacía y no es una URL completa, le añadimos el prefijo.
    if (fotoUrl.isNotEmpty && !fotoUrl.startsWith('http')) {
      fotoUrl = '${Config.baseUrl}$fotoUrl';
    }
    
    await datosVivienda.setString('foto', fotoUrl);
  }

}