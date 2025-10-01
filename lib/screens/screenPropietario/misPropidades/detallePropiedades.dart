import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../config.dart';
import 'contrato.dart';
//inicio lib para sleccionar iamgenes
import 'dart:io';
import 'package:image_picker/image_picker.dart';
//fin lib para sleccionar iamgenes

//Modelo para representar los datos de la propiedad
class Propiedad {
  final int id;
  final int condominio; // Este dato no se guarda en SharedPreferences, lo dejaremos con un valor por defecto
  final int nroVivienda;
  final double precioAlquiler;
  final double precioAnticretico;
  final double superfice;
  final bool estado;
  final String fotoUrl;

  Propiedad({
    required this.id,
    this.condominio = 0, // Valor por defecto
    required this.nroVivienda,
    required this.precioAlquiler,
    required this.precioAnticretico,
    required this.superfice,
    required this.estado,
    required this.fotoUrl,
  });

  // Mét0d0 para crear una copia con valores actualizados
  Propiedad copyWith({
    double? precioAlquiler,
    double? precioAnticretico,
    bool? estado,
    String? fotoUrl,
  }) {
    return Propiedad(
      id: this.id,
      condominio: this.condominio,
      nroVivienda: this.nroVivienda,
      precioAlquiler: precioAlquiler ?? this.precioAlquiler,
      precioAnticretico: precioAnticretico ?? this.precioAnticretico,
      superfice: this.superfice,
      estado: estado ?? this.estado,
      // Si la nueva fotoUrl es nula O está vacía, se mantiene la antigua.
      fotoUrl: (fotoUrl != null && fotoUrl.isNotEmpty) ? fotoUrl : this.fotoUrl,
    );
  }
}


// 2. Pantalla para mostrar los detalles
class DetallePropiedadScreen extends StatefulWidget {
  // Ya no recibe la propiedad en el constructor
  const DetallePropiedadScreen({Key? key}) : super(key: key);
  @override
  _DetallePropiedadScreenState createState() => _DetallePropiedadScreenState();
}

class _DetallePropiedadScreenState extends State<DetallePropiedadScreen> {
  final TextEditingController _alquiler = TextEditingController();
  final TextEditingController _anticretico = TextEditingController();
  File? _imagenSeleccionada;
  final ImagePicker _picker = ImagePicker();

  Propiedad? _propiedad;
  bool _isLoading = true;
  bool mostrarCampos = false;
  late bool isDisponible;


  // Datos de ejemplo para la lista de reclamos
  final List<String> _reclamos = [
    'Fuga de agua en el baño principal.',
    'El timbre de la puerta no funciona.',
    'Bajo voltaje en las tomas de corriente de la cocina.',
  ];
  @override
  void initState() {
    super.initState();
    _cargarDatosPropiedad();
  }
  @override
  void dispose() {
    _alquiler.dispose();
    _anticretico.dispose();
    super.dispose();
  }
  // Mét0d0 para cargar los datos desde SharedPreferences
  Future<void> _cargarDatosPropiedad() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Usamos las claves del archivo guardarDatosVivienda.dart
    final id = prefs.getInt('idVivienda') ?? 0;
    final nroVivienda = prefs.getInt('nroVivienda') ?? 0;
    final precioAlquiler = prefs.getDouble('precioAlquiler') ?? 0.0;
    final precioAnticretico = prefs.getDouble('precioAnticretico') ?? 0.0;
    final superficie = prefs.getDouble('superficie') ?? 0.0;
    final estado = prefs.getBool('estado') ?? false;
    final fotoUrl = prefs.getString('foto') ?? '';

    // Creamos el objeto Propiedad con los datos cargados
    setState(() {
      _propiedad = Propiedad(
        id: id,
        nroVivienda: nroVivienda,
        precioAlquiler: precioAlquiler,
        precioAnticretico: precioAnticretico,
        superfice: superficie,
        estado: estado,
        fotoUrl: fotoUrl,
      );
      isDisponible = estado;
      _isLoading = false;
    });
  }

  // Nueva función para actualizar los datos localmente
  Future<void> _actualizarDatosLocales(double nuevoAlquiler, double nuevoAnticretico, bool nuevoEstado, [String? nuevaFotoUrl]) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('precioAlquiler', nuevoAlquiler);
    await prefs.setDouble('precioAnticretico', nuevoAnticretico);
    await prefs.setBool('estado', nuevoEstado);

    if (nuevaFotoUrl != null && nuevaFotoUrl.isNotEmpty) {
      await prefs.setString('foto', nuevaFotoUrl);
    }

    setState(() {
      _propiedad = _propiedad?.copyWith(
        precioAlquiler: nuevoAlquiler,
        precioAnticretico: nuevoAnticretico,
        estado: nuevoEstado,
        fotoUrl: nuevaFotoUrl,
      );
    });
  }


  Future<void> _seleccionarImagen() async {
    final XFile? imagen = await _picker.pickImage(source: ImageSource.gallery);
    if (imagen != null) {
      setState(() {
        _imagenSeleccionada = File(imagen.path);
      });
    }
  }

  //comunicacion con el back evento boton
  Future<void> _PatchBackEnd(double alquiler, double anticretico, bool disponible, File? foto) async {
    final url = Uri.parse('${Config.baseUrl}/residencias/vivienda/${_propiedad!.id}/');
    final prefs = await SharedPreferences.getInstance(); //esperar a que sharedpref este listo
    final token = prefs.getString('access');
    final request = http.MultipartRequest('PATCH', url);
    request.headers['Authorization'] = 'Bearer ${token}';
    request.fields['precio_alquiler'] = alquiler.toString();
    request.fields['precio_anticretico'] = anticretico.toString();
    request.fields['estado'] = disponible.toString();
    if (foto != null) {
      request.files.add(await http.MultipartFile.fromPath('foto', foto.path));
    }

    final streamedResponse = await request.send();
    
    if (streamedResponse.statusCode == 200) {
      final response = await http.Response.fromStream(streamedResponse);
      final responseData = json.decode(response.body);
      
      final String? nuevaFotoUrl = responseData['foto'];

      await _actualizarDatosLocales(alquiler, anticretico, disponible, nuevaFotoUrl);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Actualización exitosa')),
      );

      setState(() {
        _alquiler.clear();
        _anticretico.clear();
        _imagenSeleccionada = null;
        mostrarCampos = false;
      });

    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error al actualizar')),
      );
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(_isLoading ? 'Cargando...' : 'Detalle de Propiedad #${_propiedad!.nroVivienda}'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildContenido(),
    );
  }
  // Widget que construye el contenido una vez que los datos han cargado
  Widget _buildContenido() {
    Size size = MediaQuery.of(context).size;
    double alto = size.height;
    double ancho = size.width;
    if (_propiedad == null) {
      return const Center(child: Text('No se pudieron cargar los datos de la propiedad.'));
    }
    return SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Card(
                color: Colors.white,
                elevation: 4.0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.0)),
                clipBehavior: Clip.antiAlias,
                child: Image.network(
                  //l backend envía la URL completa.
                  _propiedad!.fotoUrl.isNotEmpty
                    ? _propiedad!.fotoUrl
                    : 'https://via.placeholder.com/400x250.png?text=Sin+Imagen',
                  fit: BoxFit.cover,
                  width: ancho * 0.6,
                  height: alto * 0.2,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return const Center(child: CircularProgressIndicator());
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(
                      Icons.broken_image,
                      color: Colors.indigo,
                      size: 60.0,
                    );
                  },
                ),
              ),
              const SizedBox(height: 24.0),
              Text(
                'Información General',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8.0),
              Card(
                elevation: 2.0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.0)),
                child: Column(
                  children: [
                    _buildDetailRow('Nro. Vivienda:', _propiedad!.nroVivienda.toString()),
                    _buildDetailRow('Superficie:', '${_propiedad!.superfice} m²'),
                    _buildDetailRow('Precio Alquiler:', '\$${_propiedad!.precioAlquiler.toStringAsFixed(2)}'),
                    _buildDetailRow('Precio Anticrético:', '\$${_propiedad!.precioAnticretico.toStringAsFixed(2)}'),
                    _buildDetailRow(
                      'Estado:',
                      _propiedad!.estado ? 'Disponible' : 'Ocupado',
                      highlight: true,
                      color: _propiedad!.estado ? Colors.green : Colors.red,
                    ),
                  ],
                ),
              ),

              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey,
                      spreadRadius: 2,
                      blurRadius: 5,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Visibility(
                  visible: mostrarCampos,
                  child: Column(
                    children: [
                      const SizedBox(height: 8),
                      TextField(
                        controller: _alquiler,
                        decoration: const InputDecoration(labelText: "Precio Alquiler"),
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _anticretico,
                        decoration: const InputDecoration(labelText: "Precio Anticrético"),
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 8),
                      CheckboxListTile(
                        value: isDisponible,
                        onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              isDisponible = value;
                            });
                          },
                        title: const Text('Dispoble',style: TextStyle(fontSize: 17),),
                          controlAffinity: ListTileControlAffinity.leading,
                          dense: true,
                          contentPadding: const EdgeInsets.all(0)
                      ),
                      const SizedBox(height: 8),
                      _imagenSeleccionada != null
                          ? Image.file(_imagenSeleccionada!, height: 150)
                          : const Text("No se seleccionó ninguna imagen"),
                      TextButton.icon(
                        onPressed: _seleccionarImagen,
                        icon: const Icon(Icons.photo),
                        label: const Text("Seleccionar Foto"),
                        style: TextButton.styleFrom(
                          backgroundColor: Colors.indigo,
                          foregroundColor: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(onPressed: () {
                          final double alquilerAEnviar = double.tryParse(_alquiler.text) ?? _propiedad!.precioAlquiler;
                          final double anticreticoAEnviar = double.tryParse(_anticretico.text) ?? _propiedad!.precioAnticretico;
                          _PatchBackEnd(
                            alquilerAEnviar,
                            anticreticoAEnviar,
                            isDisponible,
                            _imagenSeleccionada
                          );
                        },
                          style: TextButton.styleFrom(
                              backgroundColor: Colors.indigo,
                              foregroundColor: Colors.white),
                          child: Text('Guardar Cambios')
                      )
                    ],
                  ),
                ),
              ),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon:  Icon( mostrarCampos ? Icons.cancel : Icons.edit),
                  label: Text(
                      mostrarCampos ? 'Cancelar Cambios' : 'Editar Detalles',
                  ),
                  onPressed: () {
                    setState(() {
                      mostrarCampos = !mostrarCampos;
                      if (mostrarCampos == false){
                        _alquiler.clear();
                        _anticretico.clear();
                      }
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12.0),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.0)),
                  ),
                ),
              ),
              const SizedBox(height: 24.0),
              //##### inicio BOTON VER CONTRATO
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.folder),
                  label: const Text('Ver Contrato'),
                  onPressed: () {
                    var push = Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const ContratoScreen()));
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12.0),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.0)),
                  ),
                ),
              ),
              //##### FIN BOTON VER CONTRATO
              const SizedBox(height: 24.0),
              Text(
                'Reclamos Recientes',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8.0),
              Card(
                elevation: 2.0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.0)),
                child: _reclamos.isEmpty
                    ? const ListTile(
                        leading: Icon(Icons.check_circle_outline, color: Colors.green),
                        title: Text('No hay reclamos pendientes.'),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _reclamos.length,
                        itemBuilder: (context, index) {
                          return ListTile(
                            leading: const Icon(Icons.warning_amber_rounded, color: Colors.orange),
                            title: Text(_reclamos[index]),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      );
  }

  // Widget helper para crear filas de detalles
  Widget _buildDetailRow(String title, String value, {bool highlight = false, Color color = Colors.white}) {
    return ListTile(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      trailing: Text(
        value,
        style: TextStyle(
          fontSize: 16,
          fontWeight: highlight ? FontWeight.bold : FontWeight.normal,
          color: highlight ? color : null,
        ),
      ),
    );
  }
}