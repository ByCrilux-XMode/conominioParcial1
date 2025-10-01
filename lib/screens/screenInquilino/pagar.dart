import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path/path.dart' as path;

import '../../config.dart';

class PagarScreen extends StatefulWidget {
  const PagarScreen({Key? key}) : super(key: key);

  @override
  _PagarScreenState createState() => _PagarScreenState();
}

class _PagarScreenState extends State<PagarScreen> {
  File? _comprobanteImage;
  String? _qrUrl;
  bool _isLoading = true;
  bool _isUploading = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _fetchQRCode();
  }

  // Obtener el QR del propietario desde el backend
  Future<void> _fetchQRCode() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access');
    final username = prefs.getString('username');
    final url = Uri.parse('${Config.baseUrl}/residencias/inquilino/qrpago/?username=$username');
    try {
      final response = await http.get(
        url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token"
        },
      );
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      String baseUrl = '${Config.baseUrl}/media/';
      String qrUrl = baseUrl + data[0]['QRpago'];
      if (response.statusCode == 200) {
        setState(() {
          _qrUrl = qrUrl; // Ajusta según la respuesta de tu API
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
        _showError('No se pudo obtener el código QR');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showError('Error de conexión');
    }
  }

  // Seleccionar imagen de comprobante desde la galería
  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 800,
      );

      if (image != null) {
        setState(() {
          _comprobanteImage = File(image.path);
        });
      }
    } catch (e) {
      _showError('Error al seleccionar la imagen');
    }
  }

  // Tomar foto con la cámara
  Future<void> _takePhoto() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
        maxWidth: 800,
      );

      if (photo != null) {
        setState(() {
          _comprobanteImage = File(photo.path);
        });
      }
    } catch (e) {
      _showError('Error al tomar la foto');
    }
  }

  // Subir comprobante al backend
  Future<void> _uploadComprobante() async {
    if (_comprobanteImage == null) {
      _showError('Por favor, selecciona un comprobante');
      return;
    }

    setState(() {
      _isUploading = true;
    });

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access');

    final url = Uri.parse('${Config.baseUrl}/residencias/pagos/subir-comprobante/');

    try {
      var request = http.MultipartRequest('POST', url);

      // Agregar headers
      request.headers['Authorization'] = 'Bearer $token';

      // Agregar archivo
      request.files.add(await http.MultipartFile.fromPath(
        'comprobante', // Nombre del campo en el backend
        _comprobanteImage!.path,
        filename: path.basename(_comprobanteImage!.path),
      ));

      // Agregar datos adicionales si es necesario
      request.fields['fecha'] = DateTime.now().toIso8601String();
      request.fields['tipo'] = 'alquiler';

      final response = await request.send();
      final responseData = await response.stream.bytesToString();

      if (response.statusCode == 200 || response.statusCode == 201) {
        _showSuccess('Comprobante subido exitosamente');
        setState(() {
          _comprobanteImage = null;
        });
      } else {
        _showError('Error al subir el comprobante: ${jsonDecode(responseData)['error']}');
      }
    } catch (e) {
      _showError('Error de conexión: $e');
    } finally {
      setState(() {
        _isUploading = false;
      });
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Pagar Alquiler'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sección del Código QR
            _buildQRCard(),
            const SizedBox(height: 24),

            // Sección de Subir Comprobante
            _buildUploadCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildQRCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.qr_code, color: Colors.indigo, size: 28),
                const SizedBox(width: 12),
                const Text(
                  'Código QR para Pago',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(height: 24),
            const Text(
              'Escanea este código QR para realizar el pago:',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            Center(
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: _qrUrl != null
                    ? Image.network(
                  _qrUrl!,
                  height: 200,
                  width: 200,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return SizedBox(
                      height: 200,
                      width: 200,
                      child: Center(
                        child: CircularProgressIndicator(
                          value: loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded /
                              loadingProgress.expectedTotalBytes!
                              : null,
                        ),
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error, color: Colors.red, size: 50),
                        SizedBox(height: 8),
                        Text('Error al cargar QR'),
                      ],
                    );
                  },
                )
                    : const Column(
                  children: [
                    Icon(Icons.qr_code, size: 100, color: Colors.grey),
                    SizedBox(height: 8),
                    Text('QR no disponible'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Instrucciones:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('1. Abre tu app de banca móvil'),
            const Text('2. Escanea el código QR'),
            const Text('3. Confirma el pago del monto exacto'),
            const Text('4. Sube el comprobante de pago'),
          ],
        ),
      ),
    );
  }

  Widget _buildUploadCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.receipt_long, color: Colors.indigo, size: 28),
                const SizedBox(width: 12),
                const Text(
                  'Subir Comprobante',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(height: 24),

            // Vista previa de la imagen seleccionada
            if (_comprobanteImage != null) ...[
              Center(
                child: Container(
                  height: 200,
                  width: 200,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Image.file(
                    _comprobanteImage!,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Botones de selección
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Galería'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _takePhoto,
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Cámara'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Información de requisitos
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Requisitos del comprobante:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 4),
                  Text('• Debe ser legible'),
                  Text('• Mostrar monto y fecha'),
                  Text('• Incluir número de transacción'),
                  Text('• Formato JPG o PNG'),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Botón de subir
            SizedBox(
              width: double.infinity,
              child: _isUploading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                onPressed: _uploadComprobante,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Subir Comprobante',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}