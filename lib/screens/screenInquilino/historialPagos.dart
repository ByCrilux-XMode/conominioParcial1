import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

import '../../config.dart';

// Modelo para representar un pago
class Pago {
  final String id;
  final DateTime fechaPago;
  final double monto;
  final String estado;
  final String mes;
  final int anio;
  final String? comprobanteUrl;
  final String metodoPago;

  Pago({
    required this.id,
    required this.fechaPago,
    required this.monto,
    required this.estado,
    required this.mes,
    required this.anio,
    this.comprobanteUrl,
    required this.metodoPago,
  });

  factory Pago.fromJson(Map<String, dynamic> json) {
    return Pago(
      id: json['id'].toString(),
      fechaPago: DateTime.parse(json['fecha_pago']),
      monto: (json['monto'] as num).toDouble(),
      estado: json['estado'] ?? 'Pendiente',
      mes: json['mes'] ?? 'N/A',
      anio: json['anio'] ?? DateTime.now().year,
      comprobanteUrl: json['comprobante_url'],
      metodoPago: json['metodo_pago'] ?? 'Transferencia',
    );
  }
}

class HistorialPagosScreen extends StatefulWidget {
  const HistorialPagosScreen({Key? key}) : super(key: key);

  @override
  _HistorialPagosScreenState createState() => _HistorialPagosScreenState();
}

class _HistorialPagosScreenState extends State<HistorialPagosScreen> {
  List<Pago> _pagos = [];
  List<Pago> _pagosFiltrados = [];
  List<int> _aniosDisponibles = [];
  int? _anioSeleccionado;
  bool _isLoading = true;
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');

  @override
  void initState() {
    super.initState();
    _fetchHistorialPagos();
  }

  // Obtener historial de pagos desde el backend
  Future<void> _fetchHistorialPagos() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access');

    final url = Uri.parse('${Config.baseUrl}/residencias/pagos/mis-pagos/');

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
          _pagos = data.map((json) => Pago.fromJson(json)).toList();
          _extraerAniosDisponibles();
          _aplicarFiltro();
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
        _showError('No se pudo cargar el historial de pagos');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showError('Error de conexión: $e');
    }
  }

  // Extraer años únicos de los pagos
  void _extraerAniosDisponibles() {
    final anios = _pagos.map((pago) => pago.anio).toSet().toList();
    anios.sort((a, b) => b.compareTo(a)); // Orden descendente

    setState(() {
      _aniosDisponibles = anios;
      if (_aniosDisponibles.isNotEmpty && _anioSeleccionado == null) {
        _anioSeleccionado = _aniosDisponibles.first;
      }
    });
  }

  // Aplicar filtro por año
  void _aplicarFiltro() {
    if (_anioSeleccionado == null) {
      _pagosFiltrados = _pagos;
    } else {
      _pagosFiltrados = _pagos.where((pago) => pago.anio == _anioSeleccionado).toList();
    }
    // Ordenar por fecha (más reciente primero)
    _pagosFiltrados.sort((a, b) => b.fechaPago.compareTo(a.fechaPago));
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

  // Widget para el selector de año
  Widget _buildFiltroAnio() {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            const Icon(Icons.filter_alt, color: Colors.indigo),
            const SizedBox(width: 12),
            const Text(
              'Filtrar por año:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 16),
            DropdownButton<int>(
              value: _anioSeleccionado,
              items: _aniosDisponibles.map((int anio) {
                return DropdownMenuItem<int>(
                  value: anio,
                  child: Text(anio.toString()),
                );
              }).toList(),
              onChanged: (int? nuevoAnio) {
                setState(() {
                  _anioSeleccionado = nuevoAnio;
                  _aplicarFiltro();
                });
              },
            ),
            const Spacer(),
            Text(
              '${_pagosFiltrados.length} pagos',
              style: TextStyle(
                color: Colors.grey[600],
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Widget para mostrar estadísticas rápidas
  Widget _buildEstadisticas() {
    final totalPagado = _pagosFiltrados
        .where((pago) => pago.estado.toLowerCase() == 'pagado')
        .fold(0.0, (sum, pago) => sum + pago.monto);

    final pagosPendientes = _pagosFiltrados
        .where((pago) => pago.estado.toLowerCase() == 'pendiente')
        .length;

    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildItemEstadistica(
              'Total Pagado',
              '\Bs${totalPagado.toStringAsFixed(2)}',
              Colors.green,
            ),
            _buildItemEstadistica(
              'Pagos Pendientes',
              pagosPendientes.toString(),
              Colors.orange,
            ),
            _buildItemEstadistica(
              'Total Pagos',
              _pagosFiltrados.length.toString(),
              Colors.indigo,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemEstadistica(String titulo, String valor, Color color) {
    return Column(
      children: [
        Text(
          titulo,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          valor,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  // Widget para mostrar cada item de pago
  Widget _buildItemPago(Pago pago) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        leading: _buildIconoEstado(pago.estado),
        title: Text(
          '${pago.mes} ${pago.anio}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Fecha: ${_dateFormat.format(pago.fechaPago)}'),
            Text('Método: ${pago.metodoPago}'),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '\Bs${pago.monto.toStringAsFixed(2)}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            _buildChipEstado(pago.estado),
          ],
        ),
        onTap: () {
          _mostrarDetallesPago(pago);
        },
      ),
    );
  }

  Widget _buildIconoEstado(String estado) {
    switch (estado.toLowerCase()) {
      case 'pagado':
        return const Icon(Icons.check_circle, color: Colors.green, size: 32);
      case 'pendiente':
        return const Icon(Icons.pending, color: Colors.orange, size: 32);
      case 'atrasado':
        return const Icon(Icons.warning, color: Colors.red, size: 32);
      default:
        return const Icon(Icons.help, color: Colors.grey, size: 32);
    }
  }

  Widget _buildChipEstado(String estado) {
    Color color;
    switch (estado.toLowerCase()) {
      case 'pagado':
        color = Colors.green;
        break;
      case 'pendiente':
        color = Colors.orange;
        break;
      case 'atrasado':
        color = Colors.red;
        break;
      default:
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Text(
        estado,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // Diálogo para mostrar detalles del pago
  void _mostrarDetallesPago(Pago pago) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Pago de ${pago.mes} ${pago.anio}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetalleRow('Monto:', '\Bs${pago.monto.toStringAsFixed(2)}'),
              _buildDetalleRow('Fecha:', _dateFormat.format(pago.fechaPago)),
              _buildDetalleRow('Estado:', pago.estado),
              _buildDetalleRow('Método de pago:', pago.metodoPago),
              _buildDetalleRow('Mes:', '${pago.mes} ${pago.anio}'),
              if (pago.comprobanteUrl != null) ...[
                const SizedBox(height: 16),
                const Text(
                  'Comprobante:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () {
                    // Aquí podrías abrir el comprobante en vista completa
                  },
                  icon: const Icon(Icons.receipt),
                  label: const Text('Ver Comprobante'),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetalleRow(String titulo, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Text(
            titulo,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(width: 8),
          Text(valor),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Historial de Pagos'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _pagos.isEmpty
          ? _buildVacia()
          : Column(
        children: [
          _buildFiltroAnio(),
          _buildEstadisticas(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _fetchHistorialPagos,
              child: _pagosFiltrados.isEmpty
                  ? _buildSinResultados()
                  : ListView.builder(
                itemCount: _pagosFiltrados.length,
                itemBuilder: (context, index) {
                  return _buildItemPago(_pagosFiltrados[index]);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVacia() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            const Text(
              'No hay pagos registrados',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Aún no se han registrado pagos en tu historial.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _fetchHistorialPagos,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSinResultados() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'No hay pagos en ${_anioSeleccionado ?? "ese año"}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Intenta con otro año de filtro.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }
}