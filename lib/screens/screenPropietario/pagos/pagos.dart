import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../config.dart';

// --- 1. Modelo de Datos para un Pago Realizado ---
class PagoRealizado {
  final int id;
  final String concepto; // Ej: "Expensas", "Mantenimiento", etc.
  final double monto;
  final DateTime fecha;
  final String estado; // "Completado", "En Proceso", etc.

  PagoRealizado({
    required this.id,
    required this.concepto,
    required this.monto,
    required this.fecha,
    required this.estado,
  });
}

// --- 2. Pantalla Principal de Pagos ---
class PagosScreen extends StatefulWidget {
  const PagosScreen({Key? key}) : super(key: key);

  @override
  _PagosScreenState createState() => _PagosScreenState();
}

class _PagosScreenState extends State<PagosScreen> {
  String? _qrImageUrl; // URL del QR que sube el Administrador
  List<PagoRealizado> _listaDePagos = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  // --- 3. Lógica de Negocio ---
  Future<void> _fetchData() async {
    setState(() { _isLoading = true; _errorMessage = null; });

    // TODO: Coloca aquí las URLs de tu backend
    final urlQr = Uri.parse('${Config.baseUrl}/api/configuracion/qr-pago/');
    final urlHistorialPagos = Uri.parse('${Config.baseUrl}/api/propietario/mis-pagos/');

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access');

      // --- Obtener QR del Administrador ---
      final responseQr = await http.get(urlQr, headers: {'Authorization': 'Bearer $token'});
      if (responseQr.statusCode == 200) {
        final data = json.decode(responseQr.body);
        _qrImageUrl = data['qr_url']; // Asegúrate de que la clave 'qr_url' sea correcta
      } else {
        throw Exception('No se pudo cargar el código QR.');
      }

      // --- Obtener Historial de Pagos ---
      // Descomenta esta sección cuando tengas el endpoint listo
      /*
      final responsePagos = await http.get(urlHistorialPagos, headers: {'Authorization': 'Bearer $token'});
      if (responsePagos.statusCode == 200) {
        final List<dynamic> data = json.decode(responsePagos.body);
        _listaDePagos = data.map((p) => PagoRealizado(
          id: p['id'],
          concepto: p['concepto'],
          monto: (p['monto'] as num).toDouble(),
          fecha: DateTime.parse(p['fecha']),
          estado: p['estado'],
        )).toList();
      } else {
        throw Exception('No se pudo cargar el historial de pagos.');
      }
      */

      // --- Datos de Ejemplo (reemplazar cuando el backend esté listo) ---
      _listaDePagos = [
        PagoRealizado(id: 201, concepto: 'Expensas Enero', monto: 50.0, fecha: DateTime(2024, 1, 10), estado: 'Completado'),
        PagoRealizado(id: 202, concepto: 'Fondo de Reserva', monto: 25.0, fecha: DateTime(2024, 2, 11), estado: 'Completado'),
        PagoRealizado(id: 203, concepto: 'Expensas Marzo', monto: 50.0, fecha: DateTime(2024, 3, 10), estado: 'En Proceso'),
      ];
      // --- Fin de Datos de Ejemplo ---

    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
      print("Error en _fetchData: $e");
    } finally {
      setState(() { _isLoading = false; });
    }
  }

  // --- 4. Construcción de la Interfaz ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Realizar Pagos'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(child: Text('Error: $_errorMessage'))
              : RefreshIndicator(
                  onRefresh: _fetchData,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildQrViewerCard(),
                        const SizedBox(height: 24),
                        _buildHistorialPagosCard(),
                      ],
                    ),
                  ),
                ),
    );
  }

  // Widget para la tarjeta de visualización del QR
  Widget _buildQrViewerCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const Text('QR para Realizar Pagos', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Escanea este código para realizar el pago de expensas y otros.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 16),

            (_qrImageUrl != null && _qrImageUrl!.isNotEmpty)
              ? Image.network(_qrImageUrl!, height: 250, errorBuilder: (c, e, s) => const Icon(Icons.error, size: 50))
              : const Text('Código QR no disponible.'),
          ],
        ),
      ),
    );
  }

  // Widget para la tarjeta del historial de pagos
  Widget _buildHistorialPagosCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Historial de Mis Pagos', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Divider(height: 20),
            _listaDePagos.isEmpty
                ? const Text('Aún no has realizado ningún pago.')
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _listaDePagos.length,
                    separatorBuilder: (context, index) => const Divider(),
                    itemBuilder: (context, index) {
                      final pago = _listaDePagos[index];
                      final dateFormat = DateFormat('dd/MM/yyyy');
                      return ListTile(
                        leading: const Icon(Icons.payment, color: Colors.indigo),
                        title: Text(pago.concepto, style: const TextStyle(fontWeight: FontWeight.w500)),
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
                                color: pago.estado == 'Completado' ? Colors.green : Colors.orange,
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