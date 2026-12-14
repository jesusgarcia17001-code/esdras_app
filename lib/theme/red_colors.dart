import 'package:flutter/material.dart';
import 'app_theme.dart';

/// Paleta fija de colores para distinguir Redes.
/// Permite que una red se vea siempre con el mismo color en toda la app.
const List<Color> paletaColoresRed = [
  Color(0xFFE57373), // rojo
  Color(0xFF64B5F6), // azul
  Color(0xFF81C784), // verde
  Color(0xFFFFB74D), // naranja
  Color(0xFFBA68C8), // morado
  Color(0xFF4DD0E1), // cian
  Color(0xFFFFD54F), // amarillo
  Color(0xFFF06292), // rosado
  Color(0xFFA1887F), // marrón
  Color(0xFF90A4AE), // gris azulado
];

/// Devuelve un color para una Red. Si se le da la lista completa y
/// ordenada de IDs de redes de la iglesia (`idsOrdenados`), asigna el
/// color según la POSICIÓN de esa red en esa lista — así se garantiza
/// que dos redes nunca compartan color mientras haya 10 o menos
/// (tamaño de la paleta). Si no se da la lista (o la red no aparece
/// en ella), cae de vuelta al cálculo por hash como respaldo.
Color colorParaRed(String redId, [List<String> idsOrdenados = const []]) {
  if (redId.isEmpty) return AppColors.textoPrimario;
  final indice = idsOrdenados.indexOf(redId);
  if (indice != -1) {
    return paletaColoresRed[indice % paletaColoresRed.length];
  }
  return paletaColoresRed[redId.hashCode.abs() % paletaColoresRed.length];
}
