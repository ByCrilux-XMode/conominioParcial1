import 'package:flutter/material.dart';
import 'login.dart';
import 'package:shared_preferences/shared_preferences.dart';

class InicioScreen extends StatelessWidget {
  final Color miColor;

  const InicioScreen({super.key, required this.miColor});

  @override
  Widget build(BuildContext context) {
    Size size = MediaQuery
        .of(context)
        .size;
    double alto = size.height;
    //double ancho = size.width;
    return Container(
      decoration: BoxDecoration(
        color: Theme
            .of(context)
            .colorScheme
            .surface,
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget> [
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                children: [
                  TextSpan(
                    text: 'Bienvenido\n',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: alto * 0.05,
                      fontFamily: 'Georgia',
                      //decoration: TextDecoration.none,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextSpan(
                    text: 'TuCondominioApp',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: alto * 0.02,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ],
              ),
            ),
            Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon( //iconito del condominio
                    Icons.home,
                    color: Theme.of(context).colorScheme.onSurface,
                    size: 50,
                  ),
                  Icon( //iconito del condominio
                    Icons.home,
                    color: Theme.of(context).colorScheme.onSurface,
                    size: 50,
                  ),
                ],

            ),
            SizedBox(height: 10), //cAJITA del boton
            ElevatedButton(
              onPressed: () {

                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const Login()), //aqui le digo que vaya a la pantalla login - imporatando la ruta donde esta login,dart
                );
                //print("mensajeprueba");
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Theme.of(context).colorScheme.onPrimary,
              ),
              child: const Text(
                "Entrar",
              ),
            ),
          ],
        ),
      ),
    );
  }
}
