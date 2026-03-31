import 'package:flutter/material.dart';

import 'home_page.dart' as landing;

class Home extends StatelessWidget {
  final String name;

  const Home({super.key, this.name = ''});

  @override
  Widget build(BuildContext context) {
    return const landing.HomePage();
  }
}
