part of 'model.dart';

// Eight annular sectors share a pair of central bearing pieces.
final _sites = <Site>[
  for (int i = 0; i < 8; i++)
    (
      3.83 * sin(.45 + i * pi / 4),
      i.isEven ? .21 : -.47,
      3.83 * cos(.45 + i * pi / 4),
    ),
  (0, -1.09, 0),
  (0, .96, 0),
];
