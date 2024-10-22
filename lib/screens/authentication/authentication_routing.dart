import 'package:flutter/material.dart';
import 'login.dart';
import 'register.dart';

class AuthenticationRouting extends StatefulWidget {
  const AuthenticationRouting({super.key});

  @override
  State<AuthenticationRouting> createState() => _AuthenticationRoutingState();
}

class _AuthenticationRoutingState extends State<AuthenticationRouting> {
  bool authenticationPage = true;
  void togglePages() {
    setState(() {
      authenticationPage = !authenticationPage;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (authenticationPage) {
      return Login(
        onTap: togglePages,
      );
    } else {
      return Register(
        onTap: togglePages,
      );
    }
  }
}
