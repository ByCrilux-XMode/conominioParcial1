import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../config.dart';
import '../../../widgets/guardarDatosVivienda.dart';
import 'detallePropiedades.dart';

class MisPropiedadesScreen extends StatefulWidget {
  const MisPropiedadesScreen({Key? key}) : super(key: key);
  @override
  State<MisPropiedadesScreen> createState() => _MisPropiedadesScreenState();
}

class _MisPropiedadesScreenState extends State<MisPropiedadesScreen> {

  /*Future _prueba() async {
    final url = Uri.parse('http://10.0.2.2:8080/residencias/propietario/misviviendas/');
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access');
    final response = await http.get(url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token"
        }
    );
    if (response.statusCode == 200){
      final data = jsonDecode(response.body);
      print("Datos recibidos del backend: $data");
    }else {
      print("Error: ${response.statusCode}");
    }}*/

  /*mis datos de guia
  [
  {id: 1, estado: true, propietario: 1, vivienda: //map1
                                                {id: 1,
                                                condominio: 1,
                                                nro_vivienda: 101,
                                                precio_alquiler: 1001,
                                                precio_anticretico: 50001,
                                                superfice: 100,
                                                estado: true,
                                                foto: null
                                                }


    },
  {id: 2, estado: true, propietario: 1, vivienda: //map2
                                                {id: 2,
                                                condominio: 1,
                                                nro_vivienda: 102,
                                                precio_alquiler: 1002,
                                                precio_anticretico: 50002,
                                                superfice: 100,
                                                estado: true,
                                                foto: null
                                                }
    },
  ]

   */

  Future<List<dynamic>> fetchPropiedades() async {
    final url = Uri.parse('${Config.baseUrl}/residencias/propietario/misviviendas/');
    final prefs = await SharedPreferences.getInstance(); //esperar a que sharedpref este listo
    final token = prefs.getString('access');
    final response = await http.get(url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token"
        }
    );
    print(response.body);
    //[{"id":1,"estado":true,"propietario":1,"vivienda":{"id":1,"condominio":1,"nro_vivienda":101,"precio_alquiler":1001,"precio_anticretico":50001,"superficie":100,"estado":false,"foto":null}},{"id":2,"estado":true,"propietario":1,"vivienda":{"id":2,"condominio":1,"nro_vivienda":102,"precio_alquiler":10,"precio_anticretico":50002,"superficie":100,"estado":true,"foto":null}}]


    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      //await prefs.setString('idPropietario', data[0]['propietario'].toString());
      //print("Datos recibidos del backend: $data");
      return data;
    } else {
      //print("Error: ${response.statusCode}");
      throw Exception("Error al cargar propiedades");
    }

  }

  @override
  Widget build(BuildContext context) {
    Size size = MediaQuery.of(context).size;
    double alto = size.height;
    double ancho = size.width;
    return Theme(
      data: ThemeData.dark(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mis Propiedades'),
        ),
        body: FutureBuilder<List<dynamic>>(
          future: fetchPropiedades(), // llama al metodo fetchPropiedades() que es asincrono
          builder: (context, snapshot) { //estas opciones se mostraran mientras el snapshort que es el fetchPropiedades() no termine de cargar/consultar
            if (snapshot.connectionState == ConnectionState.waiting) { //mientras esta en espera de carga
              return const Center(child: CircularProgressIndicator());
            } else if (snapshot.hasError) { // si hay error
              return Center(child: Text('Error: ${snapshot.error}'));
            }else if (!snapshot.hasData || snapshot.data!.isEmpty) { //si tod0 salio bien = false y no hay datos
              return Center(child: Text("No hay propiedades"));
            } else{ //si tod0 esta bien
              final propiedades = snapshot.data; //snap es el resultado que regresa Future<List<dynamic>> fetchPropiedades() async {
              return ListView.builder(
                itemCount: propiedades!.length,
                itemBuilder: (context, index) {
                  final propiedad = propiedades[index]; //indica el elemento de la lista que se va a mostrar qeu corresponde a la tajeta
                  return Card( // carta inicio
                      color: Colors.white,
                      elevation: 10,
                      child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: ancho*0.9,
                              height: alto * 0.2,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                image: DecorationImage(
                                  image: (propiedad['vivienda']['foto'] != null && propiedad['vivienda']['foto'] != '')
                                      ? NetworkImage('${Config.baseUrl}${propiedad['vivienda']['foto']}')
                                      : const NetworkImage('${Config.baseUrl}/media/vivienda/def.png'),
                                  fit: BoxFit.fill,
                                ),
                              ),
                            ),
                            TextButton(
                                style: TextButton.styleFrom(
                                    backgroundColor: Colors.indigo.shade500,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    )
                                ),
                                onPressed: () async {
                                  final guardador = guardarDatosVivienda();
                                  await guardador.guardarDatosDeVivienda(propiedad['vivienda']);
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (context) => DetallePropiedadScreen()),
                                  );
                                },
                                child:Text(
                                  'Ver Detalles',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16
                                  ),
                                )
                            ),
                          ]
                      )
                  );//cartafin
                }
              );
            }
          }// fin futerebuilder
        ),
      ),
    );
  }
}
