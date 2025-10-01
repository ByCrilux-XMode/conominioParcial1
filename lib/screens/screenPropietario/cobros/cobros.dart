import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../config.dart';

// --- 1. Modelo de Datos para un Pago ---
class Pago {
  final int id;
  final String nota;
  final double monto;
  final DateTime fecha;
  final String estado; // "Verificado", "Pendiente", etc.

  Pago({
    required this.id,
    required this.nota,
    required this.monto,
    required this.fecha,
    required this.estado,
  });
}

// --- 2. Pantalla Principal de Cobros ---
class CobrosScreen extends StatefulWidget {
  const CobrosScreen({Key? key}) : super(key: key);

  @override
  _CobrosScreenState createState() => _CobrosScreenState();
}

class _CobrosScreenState extends State<CobrosScreen> {
  final ImagePicker _picker = ImagePicker();
  File? _nuevoQrSeleccionado;
  String? _qrImageUrl; // URL del QR guardado en el backend
  List<Pago> _listaDePagos = [];
  bool _isLoading = true;
  bool _isUploading = false; // Estado para controlar el proceso de subida

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  // --- 3. Lógica de Negocio ---

  Future<void> _fetchData() async {
    setState(() { _isLoading = true; });

    try {
      final preft = await SharedPreferences.getInstance();
      final idPropietario = preft.getInt('idPropietario');
      final token = preft.getString('access');

      if (idPropietario == null || token == null) {
        throw Exception("Falta información de autenticación.");
      }

      final url = Uri.parse('${Config.baseUrl}/residencias/propietario/$idPropietario/');
      final response = await http.get(url, headers: {
        'Authorization': 'Bearer $token',
      });
      
      String? qrUrlFromBackend;
      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        qrUrlFromBackend = responseData['QRpago']; 
      } else {
        print('Error al obtener datos del propietario: ${response.statusCode}');
      }

      // TODO: Implementar la llamada real para obtener la lista de pagos
      _listaDePagos = [
        Pago(id: 105, nota: 'Pago Alquiler Enero', monto: 450.0, fecha: DateTime(2024, 1, 5), estado: 'Verificado'),
        Pago(id: 106, nota: 'Pago Alquiler Febrero', monto: 450.0, fecha: DateTime(2024, 2, 6), estado: 'Verificado'),
        Pago(id: 107, nota: 'Pago Alquiler Marzo', monto: 450.0, fecha: DateTime(2024, 3, 4), estado: 'Pendiente'),
      ];
      
      setState(() {
        _qrImageUrl = qrUrlFromBackend; 
        _isLoading = false;
      });

    } catch (e) {
      print("Error en _fetchData: $e");
      setState(() { _isLoading = false; });
    }
  }

  Future<void> _seleccionarQr() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _nuevoQrSeleccionado = File(image.path);
      });
    }
  }

  Future<void> _subirNuevoQr() async {
    if (_nuevoQrSeleccionado == null) return;
    setState(() { _isUploading = true; });

    try {
      final preft = await SharedPreferences.getInstance();
      final idPropietario = preft.getInt('idPropietario');
      final token = preft.getString('access');

      if (idPropietario == null || token == null) {
        throw Exception("Falta información de autenticación.");
      }

      final url = Uri.parse('${Config.baseUrl}/residencias/propietario/$idPropietario/');
      final request = http.MultipartRequest('PATCH', url);
      request.headers['Authorization'] = 'Bearer $token';
      request.files.add(await http.MultipartFile.fromPath('QRpago', _nuevoQrSeleccionado!.path));
      
      final streamedResponse = await request.send();
      
      if (streamedResponse.statusCode == 200) {
        final response = await http.Response.fromStream(streamedResponse);
        final responseData = json.decode(response.body);
        final nuevaUrl = responseData['QRpago'];

        if (nuevaUrl != null) {
          setState(() {
            _qrImageUrl = nuevaUrl;
            _nuevoQrSeleccionado = null;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('¡QR actualizado con éxito!'), backgroundColor: Colors.green),
          );
        }
      } else {
        final responseBody = await streamedResponse.stream.bytesToString();
        throw Exception('Error del servidor: ${streamedResponse.statusCode}. Respuesta: $responseBody');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al subir el QR: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() { _isUploading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Gestión de Cobros'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildQrManagementCard(),
                  const SizedBox(height: 24),
                  _buildHistorialPagosCard(),
                ],
              ),
            ),
    );
  }

  Widget _buildQrManagementCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const Text('Mi Código QR para Cobros', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            
            _nuevoQrSeleccionado != null
              ? Image.file(_nuevoQrSeleccionado!, height: 200)
              : (_qrImageUrl != null && _qrImageUrl!.isNotEmpty
                  ? Image.network(_qrImageUrl!, height: 200, errorBuilder: (c, e, s) => const Icon(Icons.error, size: 50))
                  : const Text('No has subido un código QR.')),
            
            const SizedBox(height: 16),

            if (_isUploading)
              const CircularProgressIndicator()
            else if (_nuevoQrSeleccionado != null)
              ElevatedButton.icon(
                icon: const Icon(Icons.save),
                label: const Text('Guardar Nuevo QR'),
                onPressed: _subirNuevoQr,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
              )
            else
              ElevatedButton.icon(
                icon: const Icon(Icons.edit),
                label: const Text('Cambiar QR'),
                onPressed: _seleccionarQr,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, foregroundColor: Colors.white),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistorialPagosCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Historial de Pagos Recibidos', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Divider(height: 20),
            _listaDePagos.isEmpty
                ? const Text('Aún no se han registrado pagos.')
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _listaDePagos.length,
                    separatorBuilder: (context, index) => const Divider(),
                    itemBuilder: (context, index) {
                      final pago = _listaDePagos[index];
                      final dateFormat = DateFormat('dd/MM/yyyy');
                      return ListTile(
                        leading: const Icon(Icons.receipt_long, color: Colors.indigo),
                        title: Text(pago.nota, style: const TextStyle(fontWeight: FontWeight.w500)),
                        subtitle: Text('ID: ${pago.id} - ${dateFormat.format(pago.fecha)}'),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '\$${pago.monto.toStringAsFixed(2)}',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.green),
                            ),
                            Text(
                              pago.estado,
                              style: TextStyle(
                                color: pago.estado == 'Verificado' ? Colors.green : Colors.orange,
                                fontSize: 12
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ],
        ),
      ),
    );
  }
}