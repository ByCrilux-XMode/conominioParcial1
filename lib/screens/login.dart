import 'package:flutter/material.dart';
import '../config.dart';
import 'dashboard.dart'; // Asegúrate que UserRole está importado, ya está en dashboard.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'inicio.dart';


class Login extends StatelessWidget {
  const Login({super.key});


  @override
  Widget build(BuildContext context) {
    final bool isSmallScreen = MediaQuery.of(context).size.width < 600;
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Center(
        child: isSmallScreen
            ? const Column(
          mainAxisSize: MainAxisSize.min,
          children: [_Logo(), _FormContent()],
        )
            : Container(
          padding: const EdgeInsets.all(32.0),
          constraints: const BoxConstraints(maxWidth: 800),
          child: const Row(
            children: [
              Expanded(child: _Logo()),
              Expanded(child: Center(child: _FormContent())),
            ],
          ),
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    final bool isSmallScreen = MediaQuery.of(context).size.width < 600;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
            Icons.home,
            size: isSmallScreen ? 100 : 200,
            color: Theme.of(context).colorScheme.onSurface,
        ),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            "TuCondomioApp",
            textAlign: TextAlign.center,
            style: isSmallScreen
                ? Theme.of(context).textTheme.titleMedium
                : Theme.of(context).textTheme.titleSmall,
          ),
        ),
      ],
    );
  }
}

class _FormContent extends StatefulWidget {
  const _FormContent();

  @override
  State<_FormContent> createState() => __FormContentState();
}

class __FormContentState extends State<_FormContent> {
  bool _isPasswordVisible = false;
  bool _rememberMe = false;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late TextEditingController _usernameController;
  late TextEditingController _passwordController;
  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController();
    _passwordController = TextEditingController();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _rememberMe = prefs.getBool('remember_me') ?? false;
      if (_rememberMe) {
        _usernameController.text = prefs.getString('username') ?? '';
        //_passwordController.text = prefs.getString('password') ?? '';
      }
    });
  }
  Future<void> guardarLogin(bool logeado) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', logeado);
  }

  Future<void> guardarDatosUsuario(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('access', data['access'] ?? '');
    await prefs.setString('email', data['email'] ?? '');
    await prefs.setString('nombre', data['nombre'] ?? '');
    await prefs.setString('apellido', data['apellido'] ?? '');
    List<String> roles = List<String>.from(data['roles'] ?? []);
    await prefs.setStringList('roles', roles);
  }
  //login
  Future<UserRole?> _loginUser(String username, String password) async {
    final url = Uri.parse('${Config.baseUrl}/usuario/login/');
    final response = await http.post(url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "username": username,
          "password": password,
        }) );
    if (response.statusCode == 200) { //si tod0 sale bien
      final data = jsonDecode(response.body);
      await guardarDatosUsuario(data);
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('access', data['access']);
      await prefs.setString('email', data['email']);
      await prefs.setString('nombre', data['nombre']);
      await prefs.setString('apellido', data['apellido']);

      List<String> roles = List<String>.from(data['roles']);
      await prefs.setStringList('roles', roles);
      // roles
      String rolString = roles.isNotEmpty ? roles[0] : '';
      switch (rolString.toLowerCase()) {
        case 'propietario':
        //guardar id del propietario
          final url2 = Uri.parse('${Config.baseUrl}/residencias/propietario/idpropietario/');
          final token = prefs.getString('access');
          final response2 = await http.get(url2,headers: {
            "Content-Type": "application/json",
            "Authorization": "Bearer $token"
          });
          final Map<String, dynamic> data2 = jsonDecode(response2.body);
          final int idPropietario = data2['id'];
          //seguarda id del propietario
          await prefs.setInt('idPropietario', idPropietario);
          return UserRole.propietario;
        case 'inquilino':
          return UserRole.inquilino;
        case 'seguridad':
          return UserRole.seguridad;
        default:
          return null;
      }
    } else {
      print('Error login: ${response.statusCode}');
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {

    return Container(
      constraints: const BoxConstraints(maxWidth: 300),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextFormField(
              controller: _usernameController, // Asignar controlador
              cursorColor: Colors.indigo,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Ingresar un Usuario';
                }
                return null;
              },
              decoration: const InputDecoration(
                labelText: 'Usuario',
                labelStyle: const TextStyle(
                  color: Colors.indigo
                ),
                hintText: 'ingrese nombre de usuario',
                prefixIcon: Icon(Icons.person_outline),
                enabledBorder: const OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(40)),
                  borderSide: BorderSide(
                    color: Colors.indigo,
                    style: BorderStyle.solid,
                    width: 1,
                  ),
                ),
                focusedBorder:OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(40)),
                  borderSide: BorderSide(
                    color: Colors.indigo,
                    style: BorderStyle.solid,
                    width: 1,
                  ),
                ),
              ),
            ),
            _gap(),
            TextFormField(
              controller: _passwordController, // Asignar controlador
              cursorColor: Colors.indigo,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Por favor ingresa un texto';
                }
                if (value.length < 6) {
                  return 'La contraseña debe tener al menos 6 caracteres';
                }
                return null;
              },
              obscureText: !_isPasswordVisible,
              decoration: InputDecoration(
                labelText: 'Contraseña',
                labelStyle: const TextStyle(
                  color: Colors.indigo,
                ),
                hintText: 'Ingresa tu contraseña',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                enabledBorder: const OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(40)),
                  borderSide: BorderSide(
                    color: Colors.indigo,
                    style: BorderStyle.solid,
                    width: 1,
                  ),
                ),
                focusedBorder: const OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(40)),
                  borderSide: BorderSide(
                    color: Colors.indigo,
                    style: BorderStyle.solid,
                    width: 1,
                  ),
                ),
                suffixIcon: IconButton(
                  icon: Icon(
                    _isPasswordVisible
                        ? Icons.visibility_off
                        : Icons.visibility,
                  ),
                  color: Colors.indigo,
                  onPressed: () {
                    setState(() {
                      _isPasswordVisible = !_isPasswordVisible;
                    });
                  },
                ),
              ),
            ),
            _gap(),
            CheckboxListTile(
              value: _rememberMe,
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _rememberMe = value;
                });
              },
              title: const Text('Recuerdame'),
              controlAffinity: ListTileControlAffinity.leading,
              dense: true,
              contentPadding: const EdgeInsets.all(0)
            ),
            _gap(),
            SizedBox(
              width: double.infinity,
              child:  ElevatedButton(
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(40),
                  ),
                  backgroundColor: Colors.orange,
                ),
                child: const Padding(
                  padding: EdgeInsets.all(10.0),
                  child: const Text(
                    'Ingresar',
                    style: TextStyle(fontSize: 16,
                        fontWeight: FontWeight.bold,
                      color: Colors.white
                    ),
                  ),
                ),
                onPressed: () async { // Convertir a async para esperar el login
                  if (_formKey.currentState?.validate() ?? false) {
                    UserRole? userRole = await _loginUser(
                        _usernameController.text, 
                        _passwordController.text
                    );

                    if (userRole != null && mounted) { // Verificar si el widget está montado
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setString('usernameInterno', _usernameController.text);
                      await prefs.setString('passwordInterno', _passwordController.text);
                      if (_rememberMe) {
                        await prefs.setBool('remember_me', true);
                        await prefs.setString('username', _usernameController.text);
                        await prefs.setString('password', _passwordController.text);
                      } else {
                        await prefs.remove('remember_me');
                        await prefs.remove('username');
                        await prefs.remove('password');
                      }

                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (context) => DashboardScreen(userRole: userRole, nombre: prefs.getString('nombre') ?? ''
                        ,apellido: prefs.getString('apellido') ?? '')),
                      );
                    } else if (mounted) {
                       // Mostrar error si el login falla y el widget está montado
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Usuario o contraseña incorrectos.')),
                      );
                    }
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _gap() => const SizedBox(height: 16);

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}