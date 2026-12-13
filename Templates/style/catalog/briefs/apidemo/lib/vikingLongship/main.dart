import 'package:flutter/material.dart';

import 'native_view.dart' if (dart.library.js_interop) 'web_view.dart';

void main() {
  runApp(
    const MaterialApp(
      title: 'Northbound.',
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Color(0xff172722),
        body: SafeArea(
          child: SizedBox.expand(
            child: VoyageView(asset: 'lib/vikingLongship/northbound.html'),
          ),
        ),
      ),
    ),
  );
}
