import 'package:condominio_app/screens/screenInquilino/historialPagos.dart';
import 'package:condominio_app/screens/screenInquilino/miContrato.dart';
import 'package:condominio_app/screens/screenInquilino/pagar.dart';
import 'package:condominio_app/screens/screenInquilino/reclamos.dart';
import 'package:condominio_app/screens/screenPropietario/cobros/cobros.dart';
import 'package:condominio_app/screens/screenPropietario/pagos/pagos.dart';
import 'package:condominio_app/screens/seguridad/controlAcceso.dart';
import 'package:flutter/material.dart';
import 'screenPropietario/misPropidades/mis_propiedades_screen.dart';

// 1. Definir los roles, incluyendo 'seguridad' y eliminando 'admin'
enum UserRole { propietario, inquilino, seguridad }

class DashboardScreen extends StatefulWidget {
  final UserRole userRole; // Parámetro para recibir el rol
  final String nombre;
  final String apellido;

  // Constructor actualizado para requerir userRole, nombre y apellido
  DashboardScreen({Key? key, required this.userRole, required this.nombre, required this.apellido}) : super(key: key);

  @override
  _DashboardScreenState createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  late UserRole _currentUserRole;

  // Opciones de menú sin el rol de 'admin'
  final Map<UserRole, List<String>> _menuItemsByRole = {
    UserRole.propietario: ['Mis Propiedades', 'Cobros', 'Pagos', 'Notificaciones'],
    UserRole.inquilino: ['Mi Contrato', 'Pagar', 'Historial Pagos', 'Reclamos'],
    UserRole.seguridad: ['Control de Acceso', 'Bitácora de Novedades', 'Directorio', 'Emergencias'],
  };

  List<String> get _currentMenuItems => _menuItemsByRole[_currentUserRole] ?? [];
  @override
  void initState() {
    super.initState();
    _currentUserRole = widget.userRole;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final bool isLargeScreen = width > 800;

    return Theme(
      data: ThemeData.dark(),
      child: Scaffold(
        key: _scaffoldKey,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          titleSpacing: 0,
          leading: isLargeScreen
              ? null
              : IconButton(
                  icon: const Icon(Icons.menu),
                  onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                ),
          title: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  "TuCondominioApp",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (isLargeScreen) Expanded(child: _navBarItems()),
              ],
            ),
          ),
          actions: [
            Padding(
              padding: EdgeInsets.only(right: 16.0),
              child: CircleAvatar(
                backgroundColor: Colors.indigo,
                child: _ProfileIcon(),
              ),
            ),
          ],
        ),
        drawer: isLargeScreen ? null : _drawer(),
        body: _buildRoleSpecificDashboard(),
      ),
    );
  }

  Widget _drawer() => Drawer(
        child: ListView(
          children: [
            UserAccountsDrawerHeader(
              accountName: Text('${widget.nombre} ${widget.apellido}'),
              accountEmail: Text(_currentUserRole.toString().split('.').last),
              currentAccountPicture: CircleAvatar(
                backgroundColor: Colors.white,
                child: Text(
                  '${widget.nombre[0]}${widget.apellido[0]}',
                  style: TextStyle(fontSize: 40.0, color: Colors.indigo),
                ),
              ),
              decoration: BoxDecoration(color: Colors.indigo),
            ),
            ..._currentMenuItems
              .map(
                (item) => ListTile(
                  onTap: () {
                    _scaffoldKey.currentState?.openEndDrawer();
                    if (item == 'Mis Propiedades') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const MisPropiedadesScreen()),
                      );
                    } else if (item == 'Cobros') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const CobrosScreen()),
                      );
                    } else if (item == 'Pagos'){
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const PagosScreen()),
                      );
                    }
                    else if (item == 'Notificaciones') {

                    } else if (item == 'Mi Contrato'){
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const MiContratoScreen()),
                      );
                    } else if (item == 'Pagar'){
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const PagarScreen()),
                      );
                    } else if (item == 'Historial Pagos'){
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const HistorialPagosScreen()),
                      );
                    } else if (item == 'Reclamos'){
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ReclamosScreen()),
                      );
                    }else if(item == 'Control de Acceso'){
                      Navigator.push(
                          context,
                        MaterialPageRoute(builder: (context) => const ControlAccesoScreen()),
                      );
                    }{
                      print('$item tapped');
                    }
                  },
                  title: Text(item),
                ),
              )
              .toList(),
          ],
        ),
      );

  Widget _navBarItems() => Row(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: _currentMenuItems
            .map(
              (item) => InkWell(
                onTap: () {
                   if (item == 'Mis Propiedades') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const MisPropiedadesScreen()),
                      );
                    } else {
                      print('$item tapped');
                    }
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 24.0,
                    horizontal: 16,
                  ),
                  child: Text(item, style: const TextStyle(fontSize: 18)),
                ),
              ),
            )
            .toList(),
      );

  Widget _buildRoleSpecificDashboard() {
    // Switch actualizado sin el caso 'admin'
    switch (_currentUserRole) {
      case UserRole.propietario:
        return _PropietarioDashboard(nombre: widget.nombre, apellido: widget.apellido);
      case UserRole.inquilino:
        return _InquilinoDashboard(nombre: widget.nombre, apellido: widget.apellido);
      case UserRole.seguridad:
        return _SeguridadDashboard(nombre: widget.nombre, apellido: widget.apellido);
      default:
        return Center(child: Text('Rol no reconocido.'));
    }
  }
}

// Dashboards por Rol (actualizados para aceptar y mostrar nombre y apellido)
class _PropietarioDashboard extends StatelessWidget {
  final String nombre;
  final String apellido;
  const _PropietarioDashboard({required this.nombre, required this.apellido});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('Bienvenido, $nombre $apellido', style: Theme.of(context).textTheme.headlineSmall),
          Text('Dashboard Propietario', style: Theme.of(context).textTheme.headlineMedium),
          SizedBox(height: 20),
          //ElevatedButton(onPressed: () {}, child: Text('Ver Saldos Pendientes')),
          //ElevatedButton(onPressed: () {}, child: Text('Historial de Comunicados')),
        ],
      ),
    );
  }
}

class _InquilinoDashboard extends StatelessWidget {
  final String nombre;
  final String apellido;
  const _InquilinoDashboard({required this.nombre, required this.apellido});

  @override
  Widget build(BuildContext context) {
     return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('Bienvenido, $nombre $apellido', style: Theme.of(context).textTheme.headlineSmall),
          Text('Dashboard Inquilino', style: Theme.of(context).textTheme.headlineMedium),
          SizedBox(height: 20),
          //ElevatedButton(onPressed: () {}, child: Text('Pagar Alquiler')),
          //ElevatedButton(onPressed: () {}, child: Text('Ver Normas del Condominio')),
        ],
      ),
    );
  }
}

class _SeguridadDashboard extends StatelessWidget {
  final String nombre;
  final String apellido;
  const _SeguridadDashboard({required this.nombre, required this.apellido});

  @override
  Widget build(BuildContext context) {
     return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('Bienvenido, $nombre $apellido', style: Theme.of(context).textTheme.headlineSmall),
          Text('Dashboard Seguridad', style: Theme.of(context).textTheme.headlineMedium),
          SizedBox(height: 20),
          ElevatedButton(onPressed: () {}, child: Text('Registrar Visita')),
          ElevatedButton(onPressed: () {}, child: Text('Consultar Placa')),
        ],
      ),
    );
  }
}

// --- Icono de Perfil y Menú ---
enum Menu { itemOne, itemTwo, itemThree }

class _ProfileIcon extends StatelessWidget {
  const _ProfileIcon();

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<Menu>(
      icon: const Icon(Icons.person),
      offset: const Offset(0, 40),
      onSelected: (value) {
         switch (value) {
          case Menu.itemOne:
            print('item 1 seleccionado');
            break;
          case Menu.itemTwo:
            print('item 2 seleccionado');
            break;
          case Menu.itemThree:
            print('item 3 seleccionado');
            break;
        }
      },
      itemBuilder: (BuildContext context) => <PopupMenuEntry<Menu>>[
        const PopupMenuItem<Menu>(value: Menu.itemOne, child: Text('Cuenta')),
        const PopupMenuItem<Menu>(value: Menu.itemTwo, child: Text('Configuración')),
        const PopupMenuItem<Menu>(value: Menu.itemThree, child: Text('Cerrar Sesión')),
      ],
    );
  }
}