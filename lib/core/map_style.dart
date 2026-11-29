/// Estilo del mapa de Google con los colores del diseño: fondo verde suave,
/// parques más verdes, agua celeste, calles blancas y sin comercios ni tránsito.
const mapStyleJson = '''
[
  {"elementType":"geometry","stylers":[{"color":"#E9F3E4"}]},
  {"elementType":"labels.icon","stylers":[{"visibility":"off"}]},
  {"elementType":"labels.text.fill","stylers":[{"color":"#4A6A60"}]},
  {"elementType":"labels.text.stroke","stylers":[{"color":"#F4FBF7"}]},
  {"featureType":"administrative","elementType":"geometry","stylers":[{"visibility":"off"}]},
  {"featureType":"landscape.man_made","elementType":"geometry","stylers":[{"color":"#F6F1E6"}]},
  {"featureType":"poi","stylers":[{"visibility":"off"}]},
  {"featureType":"poi.park","elementType":"geometry","stylers":[{"visibility":"on"},{"color":"#CDEBC8"}]},
  {"featureType":"road","elementType":"geometry","stylers":[{"color":"#FFFFFF"}]},
  {"featureType":"road","elementType":"geometry.stroke","stylers":[{"color":"#F1ECDF"}]},
  {"featureType":"transit","stylers":[{"visibility":"off"}]},
  {"featureType":"water","elementType":"geometry","stylers":[{"color":"#BFE6EC"}]}
]
''';
