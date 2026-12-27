/// Makes Google's map fit the dark theme.
const darkMapStyle = '''
[
  {"elementType":"geometry","stylers":[{"color":"#1a221d"}]},
  {"elementType":"labels.text.fill","stylers":[{"color":"#a3b0a8"}]},
  {"elementType":"labels.text.stroke","stylers":[{"color":"#101512"}]},
  {"featureType":"poi","elementType":"geometry","stylers":[{"color":"#202b25"}]},
  {"featureType":"poi.park","elementType":"geometry","stylers":[{"color":"#1c3326"}]},
  {"featureType":"road","elementType":"geometry","stylers":[{"color":"#2f3b34"}]},
  {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#435248"}]},
  {"featureType":"transit","elementType":"geometry","stylers":[{"color":"#26312b"}]},
  {"featureType":"water","elementType":"geometry","stylers":[{"color":"#0d1b22"}]}
]
''';
