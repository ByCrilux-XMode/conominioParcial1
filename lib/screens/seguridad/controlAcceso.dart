import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

import '../../config.dart';

class ControlAccesoScreen extends StatefulWidget {
  const ControlAccesoScreen({Key? key}) : super(key: key);

  @override
  _ControlAccesoScreenState createState() => _ControlAccesoScreenState();
}

class _ControlAccesoScreenState extends State<ControlAccesoScreen> {
  final ImagePicker _picker = ImagePicker();
  File? _imagenCapturada;
  bool _isProcessing = false;
  bool _showManualForm = false;

  // Controladores para el formulario manual
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _apellidoController = TextEditingController();
  final TextEditingController _cedulaController = TextEditingController();
  final TextEditingController _motivoController = TextEditingController();
  final TextEditingController _destinoController = TextEditingController();

  // Lista de registros recientes
  List<Map<String, dynamic>> _registrosRecientes = [];

  // Filtros
  String _filtroTipo = 'todos'; // 'todos', 'reconocido', 'manual'

  @override
  void initState() {
    super.initState();
    _cargarRegistrosRecientes();
  }

  // Cargar registros recientes desde el backend
  Future<void> _cargarRegistrosRecientes() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access');

    final url = Uri.parse('${Config.baseUrl}/residencias/control-acceso/registros-recientes/');

    try {
      final response = await http.get(
        url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token"
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
        setState(() {
          _registrosRecientes = data.cast<Map<String, dynamic>>();
        });
      }
    } catch (e) {
      print("Error cargando registros: $e");
    }
  }

  // Capturar imagen desde la cámara
  Future<void> _capturarImagen() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
        maxWidth: 800,
      );

      if (image != null) {
        setState(() {
          _imagenCapturada = File(image.path);
          _showManualForm = false;
        });
        _procesarReconocimientoFacial();
      }
    } catch (e) {
      _mostrarError('Error al capturar imagen: $e');
    }
  }

  // Procesar reconocimiento facial - ESPACIO PARA IA
  Future<void> _procesarReconocimientoFacial() async {
    if (_imagenCapturada == null) return;

    setState(() {
      _isProcessing = true;
    });

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access');

    // Preparar la solicitud multipart
    var request = http.MultipartRequest(
      'POST',
      Uri.parse('${Config.baseUrl}/residencias/control-acceso/reconocimiento-facial/'),
    );

    // Agregar headers
    request.headers['Authorization'] = 'Bearer $token';

    // Agregar imagen
    request.files.add(await http.MultipartFile.fromPath(
      'imagen',
      _imagenCapturada!.path,
    ));

    try {
      final response = await request.send();
      final responseData = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        final data = jsonDecode(responseData);

        if (data['persona_reconocida'] == true) {
          // Persona reconocida - autocompletar formulario
          _nombreController.text = data['nombre'] ?? '';
          _apellidoController.text = data['apellido'] ?? '';
          _cedulaController.text = data['cedula'] ?? '';
          _mostrarExito('Persona reconocida: ${data['nombre']} ${data['apellido']}');
        } else {
          // Persona no reconocida - mostrar formulario manual
          _mostrarInfo('Persona no reconocida. Complete el formulario manualmente.');
          _showManualForm = true;
        }
      } else {
        _mostrarError('Error en el reconocimiento facial');
        _showManualForm = true;
      }
    } catch (e) {
      _mostrarError('Error de conexión: $e');
      _showManualForm = true;
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  // Registrar acceso manual
  Future<void> _registrarAccesoManual() async {
    if (_nombreController.text.isEmpty || _apellidoController.text.isEmpty) {
      _mostrarError('Complete al menos nombre y apellido');
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access');

    final url = Uri.parse('${Config.baseUrl}/residencias/control-acceso/registrar-manual/');

    try {
      final response = await http.post(
        url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token"
        },
        body: jsonEncode({
          'nombre': _nombreController.text,
          'apellido': _apellidoController.text,
          'cedula': _cedulaController.text.isEmpty ? null : _cedulaController.text,
          'motivo_visita': _motivoController.text,
          'destino': _destinoController.text,
          'tipo_registro': 'manual',
          'fecha_hora': DateTime.now().toIso8601String(),
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        _mostrarExito('Acceso registrado exitosamente');
        _limpiarFormulario();
        _cargarRegistrosRecientes();
      } else {
        _mostrarError('Error al registrar acceso');
      }
    } catch (e) {
      _mostrarError('Error de conexión: $e');
    }
  }

  // Confirmar acceso de persona reconocida
  Future<void> _confirmarAccesoReconocido() async {
    if (_nombreController.text.isEmpty) {
      _mostrarError('No hay datos de persona reconocida');
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access');

    final url = Uri.parse('${Config.baseUrl}/residencias/control-acceso/registrar-reconocido/');

    try {
      final response = await http.post(
        url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token"
        },
        body: jsonEncode({
          'nombre': _nombreController.text,
          'apellido': _apellidoController.text,
          'cedula': _cedulaController.text,
          'motivo_visita': _motivoController.text,
          'destino': _destinoController.text,
          'tipo_registro': 'reconocimiento_facial',
          'fecha_hora': DateTime.now().toIso8601String(),
          'imagen_url': _imagenCapturada != null ? 'path/to/image' : null,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        _mostrarExito('Acceso confirmado para ${_nombreController.text} ${_apellidoController.text}');
        _limpiarFormulario();
        _cargarRegistrosRecientes();
      } else {
        _mostrarError('Error al confirmar acceso');
      }
    } catch (e) {
      _mostrarError('Error de conexión: $e');
    }
  }

  void _limpiarFormulario() {
    _nombreController.clear();
    _apellidoController.clear();
    _cedulaController.clear();
    _motivoController.clear();
    _destinoController.clear();
    setState(() {
      _imagenCapturada = null;
      _showManualForm = false;
    });
  }

  void _mostrarError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _mostrarExito(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _mostrarInfo(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.blue,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // Widget para la sección de captura
  Widget _buildSeccionCaptura() {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const Row(
              children: [
                Icon(Icons.camera_alt, color: Colors.indigo, size: 28),
                SizedBox(width: 12),
                Text(
                  'Reconocimiento Facial',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (_imagenCapturada != null) ...[
              Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Image.file(_imagenCapturada!, fit: BoxFit.cover),
              ),
              const SizedBox(height: 16),
            ],

            if (_isProcessing) ...[
              const Column(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Procesando reconocimiento facial...'),
                ],
              ),
            ] else if (_imagenCapturada == null) ...[
              ElevatedButton.icon(
                onPressed: _capturarImagen,
                icon: const Icon(Icons.camera_alt),
                label: const Text('Capturar Rostro'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
                ),
              ),
            ],

            if (_imagenCapturada != null && !_isProcessing) ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _capturarImagen,
                      child: const Text('Tomar Otra Foto'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _procesarReconocimientoFacial,
                      child: const Text('Procesar Nuevamente'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // Widget para el formulario de registro
  Widget _buildFormularioRegistro() {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.person_add, color: Colors.indigo, size: 28),
                SizedBox(width: 12),
                Text(
                  'Datos de la Persona',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _nombreController,
              decoration: const InputDecoration(
                labelText: 'Nombre *',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _apellidoController,
              decoration: const InputDecoration(
                labelText: 'Apellido *',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _cedulaController,
              decoration: const InputDecoration(
                labelText: 'Cédula de Identidad',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _motivoController,
              decoration: const InputDecoration(
                labelText: 'Motivo de la Visita *',
                border: OutlineInputBorder(),
                hintText: 'Ej: Visita familiar, Entrega, Mantenimiento...',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _destinoController,
              decoration: const InputDecoration(
                labelText: 'Destino (Departamento/Persona) *',
                border: OutlineInputBorder(),
                hintText: 'Ej: Depto 101, Juan Pérez...',
              ),
            ),
            const SizedBox(height: 20),

            if (_showManualForm || _imagenCapturada == null) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _registrarAccesoManual,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('Registrar Acceso Manual'),
                ),
              ),
            ] else if (_imagenCapturada != null && !_showManualForm) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _confirmarAccesoReconocido,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('Confirmar Acceso'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // Widget para registros recientes
  Widget _buildRegistrosRecientes() {
    final registrosFiltrados = _filtroTipo == 'todos'
        ? _registrosRecientes
        : _registrosRecientes.where((reg) => reg['tipo_registro'] == _filtroTipo).toList();

    return Card(
      elevation: 4,
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.history, color: Colors.indigo, size: 28),
                SizedBox(width: 12),
                Text(
                  'Registros Recientes',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Filtros
            Row(
              children: [
                const Text('Filtrar:'),
                const SizedBox(width: 12),
                ChoiceChip(
                  label: const Text('Todos'),
                  selected: _filtroTipo == 'todos',
                  onSelected: (selected) {
                    setState(() {
                      _filtroTipo = 'todos';
                    });
                  },
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Reconocidos'),
                  selected: _filtroTipo == 'reconocimiento_facial',
                  onSelected: (selected) {
                    setState(() {
                      _filtroTipo = 'reconocimiento_facial';
                    });
                  },
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Manuales'),
                  selected: _filtroTipo == 'manual',
                  onSelected: (selected) {
                    setState(() {
                      _filtroTipo = 'manual';
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),

            registrosFiltrados.isEmpty
                ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: Text('No hay registros recientes'),
              ),
            )
                : ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: registrosFiltrados.length,
              itemBuilder: (context, index) {
                final registro = registrosFiltrados[index];
                return _buildItemRegistro(registro);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemRegistro(Map<String, dynamic> registro) {
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm');
    final fecha = DateTime.parse(registro['fecha_hora']);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            registro['tipo_registro'] == 'reconocimiento_facial'
                ? Icons.face
                : Icons.edit,
            color: registro['tipo_registro'] == 'reconocimiento_facial'
                ? Colors.green
                : Colors.orange,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${registro['nombre']} ${registro['apellido']}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text('Destino: ${registro['destino']}'),
                Text('Motivo: ${registro['motivo_visita']}'),
                Text(
                  dateFormat.format(fecha),
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Control de Acceso'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildSeccionCaptura(),
            _buildFormularioRegistro(),
            _buildRegistrosRecientes(),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _apellidoController.dispose();
    _cedulaController.dispose();
    _motivoController.dispose();
    _destinoController.dispose();
    super.dispose();
  }
}