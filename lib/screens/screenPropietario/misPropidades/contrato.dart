import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

import '../../../config.dart';

// --- 1. Modelos de Datos Actualizados ---

class Inquilino {
  final String nombreCompleto;
  final String apellidoCompleto;
  final String cedula;
  final String telefono;
  final String user;
  final String email;
  final bool estado;
  final String? fotoUrl; // La foto puede ser nula

  Inquilino({
    required this.nombreCompleto,
    required this.apellidoCompleto,
    required this.cedula,
    required this.telefono,
    required this.user,
    required this.email,
    required this.estado,
    this.fotoUrl,
  });

  // Factory constructor para crear un Inquilino Principal desde el JSON
  factory Inquilino.fromJsonPrincipal(Map<String, dynamic> json) {
    final usuarioDetail = json['usuario_detail'];
    final persona = usuarioDetail['persona'];
    return Inquilino(
      nombreCompleto: persona['nombre'] ?? 'N/A',
      apellidoCompleto: persona['apellido'] ?? 'N/A',
      cedula: persona['ci'] ?? 'N/A',
      telefono: persona['telefono'] ?? 'N/A',
      user: usuarioDetail['username'] ?? 'N/A',
      email: usuarioDetail['email'] ?? 'N/A',
      estado: json['estado'] ?? false,
      fotoUrl: persona['foto'],
    );
  }

  // Factory constructor para crear un Ocupante desde el JSON
  factory Inquilino.fromJsonOcupante(Map<String, dynamic> json) {
    final persona = json['persona'];
    return Inquilino(
      nombreCompleto: persona['nombre'] ?? 'N/A',
      apellidoCompleto: persona['apellido'] ?? 'N/A',
      cedula: persona['ci'] ?? 'N/A',
      telefono: persona['telefono'] ?? 'N/A',
      user: '', // Los ocupantes no tienen usuario
      email: '', // Los ocupantes no tienen email
      estado: json['estado'] ?? false,
      fotoUrl: persona['foto'],
    );
  }
}

class Contrato {
  final String codigoContrato;
  final DateTime fechaInicio;
  final DateTime fechaFin;
  final double montoAlquiler;
  final double porcentajeExpensa;
  final String tipo;
  final Inquilino inquilinoPrincipal;
  final List<Inquilino> otrosOcupantes;

  Contrato({
    required this.codigoContrato,
    required this.fechaInicio,
    required this.fechaFin,
    required this.montoAlquiler,
    required this.porcentajeExpensa,
    required this.tipo,
    required this.inquilinoPrincipal,
    this.otrosOcupantes = const [],
  });

  // Factory constructor para crear un Contrato completo desde el JSON
  factory Contrato.fromJson(Map<String, dynamic> json) {
    final contratoData = json['contrato'];
    final ocupantesData = json['ocupantes'] as List;

    return Contrato(
      codigoContrato: contratoData['id'].toString(), // O usa 'descripcion' si lo prefieres
      fechaInicio: DateTime.parse(contratoData['fecha_ingreso']),
      fechaFin: DateTime.parse(contratoData['fecha_salida']),
      montoAlquiler: (contratoData['vivienda_detail']['precio_alquiler'] as num).toDouble(),
      porcentajeExpensa: (contratoData['porcentaje_expensa'] as num).toDouble(),
      tipo: contratoData['tipo_renta'] ?? 'N/A',
      inquilinoPrincipal: Inquilino.fromJsonPrincipal(contratoData['inquilino_detail']),
      otrosOcupantes: ocupantesData.map((ocupanteJson) => Inquilino.fromJsonOcupante(ocupanteJson)).toList(),
    );
  }
}

// --- 2. Pantalla Principal ---

class ContratoScreen extends StatefulWidget {
  const ContratoScreen({Key? key}) : super(key: key);

  @override
  _ContratoScreenState createState() => _ContratoScreenState();
}

class _ContratoScreenState extends State<ContratoScreen> {
  Contrato? _contrato;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchContratoData();
  }

  // --- 3. Consulta al Backend ---
  Future<void> _fetchContratoData() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access');
    final id = prefs.getInt('idVivienda');

    if (id == null) {
      setState(() {
        _isLoading = false;
        _contrato = null;
      });
      return;
    }

    final url = Uri.parse('${Config.baseUrl}/residencias/contrato/$id/micontrato/');

    try {
      final response = await http.get(url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token"
        }
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        setState(() {
          _contrato = Contrato.fromJson(data);
          _isLoading = false;
        });
      } else {
        // Si no hay contrato (ej. 404), o cualquier otro error
        setState(() {
          _contrato = null;
          _isLoading = false;
        });
      }
    } catch (e) {
      // Manejar errores de red
     // print("Error al obtener datos del contrato: $e");
      setState(() {
        _contrato = null;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Contrato de la Propiedad'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _contrato == null
              ? _buildNoContractView()
              : _buildContractDetails(),
    );
  }

  // --- 4. Widgets de la Interfaz ---

  Widget _buildContractDetails() {
    final dateFormat = DateFormat('dd/MM/yyyy');

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoCard(
            title: 'Detalles del Contrato',
            icon: Icons.article,
            children: [
              _buildDetailRow(Icons.qr_code, 'Código', _contrato!.codigoContrato),
              _buildDetailRow(Icons.payments, 'Tipo', _contrato!.tipo),
              _buildDetailRow(Icons.attach_money, 'Monto Mensual', '\Bs${_contrato!.montoAlquiler.toStringAsFixed(2)}'),
              _buildDetailRow(Icons.pie_chart, 'Porcentaje Expensas', '${_contrato!.porcentajeExpensa}%'),
              _buildDetailRow(Icons.calendar_today, 'Fecha de Ingreso', dateFormat.format(_contrato!.fechaInicio)),
              _buildDetailRow(Icons.event_busy, 'Fecha de Salida', dateFormat.format(_contrato!.fechaFin)),
            ],
          ),
          const SizedBox(height: 24),

          _buildInfoCard(
            title: 'Inquilino Principal',
            icon: Icons.person,
            children: [
              _buildDetailRow(Icons.person_outline, 'Nombre', _contrato!.inquilinoPrincipal.nombreCompleto),
              _buildDetailRow(Icons.person_pin_outlined, 'Apellido', _contrato!.inquilinoPrincipal.apellidoCompleto),
              _buildDetailRow(Icons.badge, 'Cédula', _contrato!.inquilinoPrincipal.cedula),
              _buildDetailRow(Icons.phone, 'Teléfono', _contrato!.inquilinoPrincipal.telefono),
              _buildDetailRow(Icons.alternate_email, 'Usuario', _contrato!.inquilinoPrincipal.user),
              _buildDetailRow(Icons.email, 'Email', _contrato!.inquilinoPrincipal.email),
              _buildDetailRow(
                _contrato!.inquilinoPrincipal.estado ? Icons.check_circle : Icons.cancel,
                'Estado',
                _contrato!.inquilinoPrincipal.estado ? 'Activo' : 'Inactivo',
              ),
            ],
          ),
          const SizedBox(height: 24),

          if (_contrato!.otrosOcupantes.isNotEmpty)
            _buildInfoCard(
              title: 'Otros Ocupantes',
              icon: Icons.people,
              children: _contrato!.otrosOcupantes.map((ocupante) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Column(
                    children: [
                      _buildDetailRow(Icons.person_outline, 'Nombre', '${ocupante.nombreCompleto} ${ocupante.apellidoCompleto}'),
                      _buildDetailRow(Icons.badge, 'Cédula', ocupante.cedula),
                       if(ocupante.telefono.isNotEmpty) _buildDetailRow(Icons.phone, 'Teléfono', ocupante.telefono),
                       const Divider(thickness: 1, height: 16)
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildNoContractView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.no_sim, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            const Text(
              'Propiedad sin Contrato Activo',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'No se encontró información de inquilinos u ocupantes para esta propiedad.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard({required String title, required IconData icon, required List<Widget> children}) {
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
                Icon(icon, color: Colors.indigo, size: 28),
                const SizedBox(width: 12),
                Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              ],
            ),
            const Divider(height: 24),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey[600]),
          const SizedBox(width: 12),
          Text('$title:', style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(width: 8),
          Expanded(child: Text(value, textAlign: TextAlign.end)),
        ],
      ),
    );
  }
}