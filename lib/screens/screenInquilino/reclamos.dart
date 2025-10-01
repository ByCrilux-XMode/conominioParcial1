import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

import '../../config.dart';

// Modelo para representar un reclamo
class Reclamo {
  final String id;
  final String titulo;
  final String descripcion;
  final String estado; // Cambiado a String
  final DateTime fechaCreacion;
  final DateTime? fechaActualizacion;
  final String? respuesta;

  Reclamo({
    required this.id,
    required this.titulo,
    required this.descripcion,
    required this.estado,
    required this.fechaCreacion,
    this.fechaActualizacion,
    this.respuesta,
  });

  factory Reclamo.fromJson(Map<String, dynamic> json) {
    String parsedEstado;
    if (json['estado'] is String) {
      parsedEstado = json['estado'];
    } else if (json['estado'] is bool) {
      // Asignación basada en el valor booleano del backend
      // TODO: Confirma qué significa true/false para el estado en tu backend.
      // Por ahora, asumimos: true -> 'pendiente', false -> 'atendido'
      parsedEstado = (json['estado'] == true) ? 'pendiente' : 'atendido';
    } else {
      parsedEstado = 'pendiente'; // Valor por defecto si es nulo o tipo inesperado
    }

    return Reclamo(
      id: json['id']?.toString() ?? '0', 
      titulo: json['titulo'] as String? ?? 'Reclamo',
      descripcion: json['descripcion'] as String? ?? '',
      estado: parsedEstado,
      fechaCreacion: (json['fecha_creacion'] != null && json['fecha_creacion'] is String)
          ? DateTime.tryParse(json['fecha_creacion']) ?? DateTime.now()
          : DateTime.now(), 
      fechaActualizacion: (json['fecha_actualizacion'] != null && json['fecha_actualizacion'] is String)
          ? DateTime.tryParse(json['fecha_actualizacion'])
          : null, 
      respuesta: json['respuesta'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'titulo': titulo,
      'descripcion': descripcion,
      'estado': estado, // El estado ya es un String aquí, lo cual es correcto para el UI
    };
  }
}

class ReclamosScreen extends StatefulWidget {
  const ReclamosScreen({Key? key}) : super(key: key);

  @override
  _ReclamosScreenState createState() => _ReclamosScreenState();
}

class _ReclamosScreenState extends State<ReclamosScreen> {
  List<Reclamo> _reclamos = [];
  List<Reclamo> _reclamosFiltrados = [];
  bool _isLoading = true;
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy HH:mm');

  String _filtroEstado = 'todos';
  final List<String> _estados = ['todos', 'pendiente', 'atendido', 'en_proceso'];

  final TextEditingController _tituloController = TextEditingController();
  final TextEditingController _descripcionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchReclamos();
  }

  Future<void> _fetchReclamos() async {
    if (!mounted) return;
    setState(() { _isLoading = true; });

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access');
    final url = Uri.parse('${Config.baseUrl}/incidencia/reclamo/mis_reclamos/');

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
        if (mounted) {
          setState(() {
            _reclamos = data.map((jsonItem) {
              try {
                return Reclamo.fromJson(jsonItem as Map<String, dynamic>);
              } catch (e, stacktrace) { // Añadido stacktrace para más detalle
                print("Error parseando Reclamo: $e, JSON: $jsonItem\nStacktrace: $stacktrace");
                return null; 
              }
            }).where((reclamo) => reclamo != null).cast<Reclamo>().toList(); 
            _aplicarFiltro();
            _isLoading = false;
          });
        }
      } else {
         if (mounted) {
          setState(() { _isLoading = false; });
          _showError('No se pudo cargar los reclamos (Error: ${response.statusCode})');
        }
      }
    } catch (e, stacktrace) {
      print("Error en _fetchReclamos: $e\nStacktrace: $stacktrace");
      if (mounted) {
        setState(() { _isLoading = false; });
        _showError('Error de conexión: $e');
      }
    }
  }

  Future<void> _crearReclamo() async {
    if (_tituloController.text.isEmpty || _descripcionController.text.isEmpty) {
      _showError('Por favor, completa todos los campos');
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access');
    final url = Uri.parse('${Config.baseUrl}/incidencia/reclamo/');

    try {
      final response = await http.post(
        url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token"
        },
        body: jsonEncode({
          'descripcion':'${_tituloController.text}: ${_descripcionController.text}',
          'fecha_resolucion': DateTime.now().toIso8601String(),
          'estado': true,
        }),
      );
      final responseBody = jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode == 200 || response.statusCode == 201) {
        _showSuccess('Reclamo enviado exitosamente');
        _limpiarFormulario();
        _fetchReclamos(); 
      } else {
        _showError('Error al crear el reclamo: ${responseBody['detail'] ?? response.reasonPhrase}');
      }
    } catch (e) {
      _showError('Error de conexión: $e');
    }
  }

  Future<void> _editarReclamo(Reclamo reclamo) async {
    _tituloController.text = reclamo.titulo;
    _descripcionController.text = reclamo.descripcion;

    final result = await showDialog(
      context: context,
      builder: (context) => _buildDialogReclamo(reclamo: reclamo),
    );

    if (result == true) {
      if (_tituloController.text.isEmpty || _descripcionController.text.isEmpty) {
        _showError('Por favor, completa todos los campos');
        return;
      }

      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access');
      final url = Uri.parse('${Config.baseUrl}/incidencia/reclamo/${reclamo.id}/'); 

      try {
        final response = await http.put(
          url,
          headers: {
            "Content-Type": "application/json",
            "Authorization": "Bearer $token"
          },
          body: jsonEncode({
            'titulo': _tituloController.text,
            'descripcion': _descripcionController.text,
            // 'estado': reclamo.estado, // No se edita el estado desde aquí usualmente.
          }),
        );
        final responseBody = jsonDecode(utf8.decode(response.bodyBytes));
        if (response.statusCode == 200) {
          _showSuccess('Reclamo actualizado exitosamente');
          _limpiarFormulario();
          _fetchReclamos();
        } else {
          _showError('Error al actualizar el reclamo: ${responseBody['detail'] ?? response.reasonPhrase}');
        }
      } catch (e) {
        _showError('Error de conexión: $e');
      }
    }
  }

  Future<void> _eliminarReclamo(Reclamo reclamo) async {
    final confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar Reclamo'),
        content: const Text('¿Estás seguro de que quieres eliminar este reclamo?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access');
      final url = Uri.parse('${Config.baseUrl}/incidencia/reclamo/${reclamo.id}/');

      try {
        final response = await http.delete(
          url,
          headers: {
            "Content-Type": "application/json",
            "Authorization": "Bearer $token"
          },
        );

        if (response.statusCode == 200 || response.statusCode == 204) { 
          _showSuccess('Reclamo eliminado exitosamente');
          _fetchReclamos();
        } else {
          try {
            final responseBody = jsonDecode(utf8.decode(response.bodyBytes));
            _showError('Error al eliminar el reclamo: ${responseBody['detail'] ?? response.reasonPhrase}');
          } catch (_) {
            _showError('Error al eliminar el reclamo (cód: ${response.statusCode})');
          }
        }
      } catch (e) {
        _showError('Error de conexión: $e');
      }
    }
  }

  void _aplicarFiltro() {
    if (!mounted) return;
    setState(() {
      if (_filtroEstado == 'todos') {
        _reclamosFiltrados = List.from(_reclamos);
      } else {
        _reclamosFiltrados = _reclamos.where((reclamo) => reclamo.estado == _filtroEstado).toList();
      }
      _reclamosFiltrados.sort((a, b) => b.fechaCreacion.compareTo(a.fechaCreacion));
    });
  }

  void _limpiarFormulario() {
    _tituloController.clear();
    _descripcionController.clear();
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.redAccent,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _showSuccess(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Widget _buildDialogReclamo({Reclamo? reclamo}) {
    bool isEditing = reclamo != null;
    if (isEditing) {
      _tituloController.text = reclamo.titulo;
      _descripcionController.text = reclamo.descripcion;
    } else {
       _limpiarFormulario(); 
    }

    return AlertDialog(
      title: Text(isEditing ? 'Editar Reclamo' : 'Nuevo Reclamo'),
      content: SingleChildScrollView(
        child: Form(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _tituloController,
                decoration: const InputDecoration(
                  labelText: 'Título',
                  border: OutlineInputBorder(),
                  hintText: 'Ej: Fuga de agua en el baño'
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Por favor, ingresa un título.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descripcionController,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Descripción',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                  hintText: 'Detalla tu reclamo aquí...'
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Por favor, ingresa una descripción.';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, foregroundColor: Colors.white),
          onPressed: () {
            Navigator.of(context).pop(true); 
          },
          child: const Text('Guardar'),
        ),
      ],
    );
  }

  Widget _buildFiltroEstados() {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Filtrar por estado:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.indigo),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _estados.map((estado) {
                bool isSelected = _filtroEstado == estado;
                return FilterChip(
                  label: Text(
                    estado[0].toUpperCase() + estado.substring(1), 
                  ),
                  selected: isSelected,
                  onSelected: (selected) {
                    if (mounted) {
                      setState(() {
                        _filtroEstado = estado;
                        _aplicarFiltro();
                      });
                    }
                  },
                  selectedColor: Colors.indigo.withOpacity(0.2),
                  checkmarkColor: Colors.indigo,
                  labelStyle: TextStyle(color: isSelected ? Colors.indigo : Colors.black87),
                  shape: StadiumBorder(side: BorderSide(color: isSelected ? Colors.indigo : Colors.grey.shade400)),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemReclamo(Reclamo reclamo) {
    return Card(
      elevation: 3,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: ExpansionTile(
        leading: _buildIconoEstado(reclamo.estado),
        title: Text(
          reclamo.titulo,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Creado: ${_dateFormat.format(reclamo.fechaCreacion)}'),
            if (reclamo.fechaActualizacion != null)
              Padding(
                padding: const EdgeInsets.only(top: 2.0),
                child: Text(
                  'Actualizado: ${_dateFormat.format(reclamo.fechaActualizacion!)}',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ),
          ],
        ),
        trailing: _buildChipEstado(reclamo.estado),
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 16.0, top: 8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Descripción:',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo),
                ),
                const SizedBox(height: 6),
                Text(reclamo.descripcion, style: const TextStyle(fontSize: 15)),
                if (reclamo.respuesta != null && reclamo.respuesta!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Respuesta de Administración:',
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green), 
                  ),
                  const SizedBox(height: 6),
                  Text(reclamo.respuesta!, style: const TextStyle(fontSize: 15, fontStyle: FontStyle.italic)),
                ],
                const SizedBox(height: 16),
                if (reclamo.estado == 'pendiente') 
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_note_outlined, color: Colors.blueAccent, size: 28),
                        tooltip: 'Editar Reclamo',
                        onPressed: () => _editarReclamo(reclamo),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 28),
                        tooltip: 'Eliminar Reclamo',
                        onPressed: () => _eliminarReclamo(reclamo),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIconoEstado(String estado) {
    switch (estado.toLowerCase()) { 
      case 'atendido':
        return const Icon(Icons.check_circle_outline, color: Colors.green, size: 36);
      case 'en_proceso':
        return const Icon(Icons.hourglass_bottom_outlined, color: Colors.orangeAccent, size: 36);
      case 'pendiente':
      default:
        return const Icon(Icons.report_problem_outlined, color: Colors.redAccent, size: 36);
    }
  }

  Widget _buildChipEstado(String estado) {
    Color color;
    String texto;

    switch (estado.toLowerCase()) { 
      case 'atendido':
        color = Colors.green;
        texto = 'Atendido';
        break;
      case 'en_proceso':
        color = Colors.orangeAccent;
        texto = 'En Proceso';
        break;
      case 'pendiente':
      default:
        color = Colors.redAccent;
        texto = 'Pendiente';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        texto,
        style: TextStyle(
          color: color,
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  void _nuevoReclamo() async {
    _limpiarFormulario(); 
    final result = await showDialog(
      context: context,
      barrierDismissible: false, 
      builder: (context) => _buildDialogReclamo(), 
    );

    if (result == true) {
      await _crearReclamo();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Mis Reclamos'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _nuevoReclamo,
        backgroundColor: Colors.indigo,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("NUEVO RECLAMO", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(Colors.indigo)))
          : Column(
        children: [
          _buildFiltroEstados(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _fetchReclamos,
              color: Colors.indigo,
              child: _reclamos.isEmpty && !_isLoading
                  ? _buildVacia()
                  : _reclamosFiltrados.isEmpty && !_isLoading
                  ? _buildSinResultados()
                  : ListView.builder(
                padding: const EdgeInsets.only(bottom: 80), 
                itemCount: _reclamosFiltrados.length,
                itemBuilder: (context, index) {
                  return _buildItemReclamo(_reclamosFiltrados[index]);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVacia() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.inbox_outlined, size: 80, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    const Text(
                      'No Tienes Reclamos Registrados',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black54),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Utiliza el botón "+" para crear un nuevo reclamo.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }
    );
  }

  Widget _buildSinResultados() {
     return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.filter_list_off_outlined, size: 80, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(
                      'No hay reclamos para el filtro "${_filtroEstado[0].toUpperCase()}${_filtroEstado.substring(1)}"',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black54),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Intenta con otro filtro o revisa todos tus reclamos.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }
    );
  }

  @override
  void dispose() {
    _tituloController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }
}
