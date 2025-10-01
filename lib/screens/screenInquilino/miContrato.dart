import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

import '../../config.dart';
//import '../screenPropietario/misPropidades/contrato.dart';

class Contrato {
  final String codigoContrato;
  final String tipo;
  final double montoAlquiler;
  final double porcentajeExpensa;
  final DateTime fechaInicio;
  final DateTime fechaFin;
  final Inquilino inquilinoPrincipal;
  final List<Inquilino> otrosOcupantes;
  final bool estado;

  Contrato({
    required this.codigoContrato,
    required this.tipo,
    required this.montoAlquiler,
    required this.porcentajeExpensa,
    required this.fechaInicio,
    required this.fechaFin,
    required this.inquilinoPrincipal,
    this.otrosOcupantes = const [],
    required this.estado,
  });

  factory Contrato.fromJson(Map<String, dynamic> json) {
    final ocupantesData = json['ocupantes'] as List? ?? [];

    return Contrato(
      codigoContrato: json['id'].toString(),
      tipo: json['tipo_renta'] ?? 'N/A',
      montoAlquiler: (json['vivienda_detail']['precio_alquiler'] as num).toDouble(),
      porcentajeExpensa: (json['porcentaje_expensa'] as num).toDouble(),
      fechaInicio: DateTime.parse(json['fecha_ingreso']),
      fechaFin: DateTime.parse(json['fecha_salida']),
      inquilinoPrincipal: Inquilino.fromJson(json['inquilino_detail']),
      otrosOcupantes: ocupantesData.map((e) => Inquilino.fromJson(e)).toList(),
      estado: json['estado'] ?? false,
    );
  }
}

class Inquilino {
  final String nombreCompleto;
  final String apellidoCompleto;
  final String cedula;
  final String telefono;
  final String email;

  Inquilino({
    required this.nombreCompleto,
    required this.apellidoCompleto,
    required this.cedula,
    required this.telefono,
    required this.email,
  });

  factory Inquilino.fromJson(Map<String, dynamic> json) {
    final persona = json['usuario_detail']['persona'];
    return Inquilino(
      nombreCompleto: persona['nombre'] ?? '',
      apellidoCompleto: persona['apellido'] ?? '',
      cedula: persona['ci'] ?? '',
      telefono: persona['telefono'] ?? '',
      email: json['usuario_detail']['email'] ?? '',
    );
  }
}


class MiContratoScreen extends StatefulWidget {
  const MiContratoScreen({Key? key}) : super(key: key);

  @override
  _MiContratoScreenState createState() => _MiContratoScreenState();
}

class _MiContratoScreenState extends State<MiContratoScreen> {
  // Contrato? _contrato; // Comentado porque _contratos es una lista
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchContratoData();
  }

  List<Contrato> _contratos = [];

  Future<void> _fetchContratoData() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access');

    // Si es así, el backend debería devolver un solo objeto de contrato, no una lista.
    // Y el parsing de JSON debería esperar un Map, no una List.
    final url = Uri.parse('${Config.baseUrl}/residencias/inquilino/micontrato/');

    try {
      final response = await http.get(
        url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
      );
      if (response.statusCode == 200) {
        // Asumiendo que el backend SIEMPRE devuelve una lista, incluso si está vacía o tiene un solo elemento.
        final data = jsonDecode(utf8.decode(response.bodyBytes)) as List;

        setState(() {
          _contratos = data.map((c) => Contrato.fromJson(c)).toList();
          _isLoading = false;
        });
      } else {
        // Si el backend devuelve un error (ej. 404 si no hay contrato), se considera lista vacía.
        print('Error o no hay contratos: ${response.statusCode}');
        setState(() {
          _contratos = [];
          _isLoading = false;
        });
      }
    } catch (e, st) {
      print('Error al cargar contratos: $e\n$st');
      setState(() {
        _contratos = [];
        _isLoading = false;
      });
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Mi Contrato'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _contratos.isEmpty
          ? _buildNoContractView()
          : _buildContractDetails(),
    );
  }

  // Widget para mostrar los detalles del contrato (o contratos)
  Widget _buildContractDetails() {
    final dateFormat = DateFormat('dd/MM/yyyy');

    // Se elimina el SingleChildScrollView exterior.
    // ListView.builder es inherentemente scrollable.
    return ListView.builder(
      padding: const EdgeInsets.all(16.0), // Padding aplicado aquí
      itemCount: _contratos.length,
      itemBuilder: (context, index) {
        final contrato = _contratos[index];
        return Card(
          margin: const EdgeInsets.symmetric(vertical: 8.0), // Ajuste de margen para mejor espaciado entre cards
          elevation: 3,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          child: Padding(
            padding: const EdgeInsets.all(16.0), // Padding interno de la Card
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _contratos.length > 1 ? 'Contrato #${index + 1}: ${contrato.codigoContrato}' : 'Código de Contrato: ${contrato.codigoContrato}',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.indigo[700]),
                ),
                const Divider(height: 20),
                _buildDetailRow(Icons.article_outlined, 'Tipo', contrato.tipo),
                _buildDetailRow(Icons.monetization_on_outlined, 'Monto Mensual', 'Bs. ${contrato.montoAlquiler.toStringAsFixed(2)}'),
                _buildDetailRow(Icons.pie_chart_outline_rounded, 'Porcentaje Expensas', '${contrato.porcentajeExpensa}%'),
                _buildDetailRow(Icons.calendar_today_outlined, 'Fecha de Inicio', dateFormat.format(contrato.fechaInicio)),
                _buildDetailRow(Icons.event_busy_outlined, 'Fecha de Fin', dateFormat.format(contrato.fechaFin)),
                _buildDetailRow(
                  contrato.estado ? Icons.check_circle_outline : Icons.cancel_outlined,
                  'Estado',
                  contrato.estado ? 'Activo' : 'Inactivo',
                  iconColor: contrato.estado ? Colors.green : Colors.red,
                  textColor: contrato.estado ? Colors.green[700]! : Colors.red[700]!,
                ),

                const SizedBox(height: 16),
                Text(
                  'Inquilino Principal',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.indigo[600]),
                ),
                const SizedBox(height: 4),
                _buildDetailRow(Icons.person_outline, 'Nombre', '${contrato.inquilinoPrincipal.nombreCompleto} ${contrato.inquilinoPrincipal.apellidoCompleto}'),
                _buildDetailRow(Icons.badge_outlined, 'Cédula', contrato.inquilinoPrincipal.cedula),
                _buildDetailRow(Icons.phone_outlined, 'Teléfono', contrato.inquilinoPrincipal.telefono),
                _buildDetailRow(Icons.email_outlined, 'Email', contrato.inquilinoPrincipal.email),
                // Si hay otros ocupantes, mostrarlos
                if (contrato.otrosOcupantes.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Otros Ocupantes',
                           style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.indigo[600]),
                        ),
                        const SizedBox(height: 4),
                        ...contrato.otrosOcupantes.map((ocupante) => Padding(
                          padding: const EdgeInsets.only(top: 4.0, bottom: 4.0, left: 8.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${ocupante.nombreCompleto} ${ocupante.apellidoCompleto} (C.I.: ${ocupante.cedula})'),
                            ],
                          ),
                        )).toList(),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildNoContractView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(Icons.assignment_late_outlined, size: 80, color: Colors.grey[500]),
            const SizedBox(height: 20),
            const Text(
              'No Tienes un Contrato Activo',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
            const SizedBox(height: 12),
            Text(
              'Actualmente no estás asociado a ningún contrato de alquiler. Si crees que esto es un error, por favor contacta con la administración.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey[700], height: 1.4),
            ),
          ],
        ),
      ),
    );
  }

  // El widget _buildInfoCard no se usa
  // Se mantiene por si se decide reestructurar la UI más adelante.
  /*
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
                Text(
                  title,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(height: 24),
            ...children,
          ],
        ),
      ),
    );
  }
  */

  Widget _buildDetailRow(
      IconData icon,
      String title,
      String value, {
        Color iconColor = Colors.grey,
        Color textColor = Colors.grey,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: 12),
          Text('$title:', style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(color: textColor),
            ),
          ),
        ],
      ),
    );
  }

}
