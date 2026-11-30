import 'package:flutter/material.dart';

const ink = Color(0xFF202020);
const page = Color(0xFFF3F4F6);
const muted = Color(0xFF6B7487);
const line = Color(0xFFE0E4EA);
const blue = Color(0xFF2864FF);
const green = Color(0xFF00B981);
const red = Color(0xFFFF4050);
const orange = Color(0xFFFF9800);

Color appInk = ink;
Color appPage = page;
Color appMuted = muted;
Color appLine = line;

void setAppColorMode(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  appInk = dark ? const Color(0xFFF1F3F6) : ink;
  appPage = dark ? const Color(0xFF14161A) : page;
  appMuted = dark ? const Color(0xFFADB5C2) : muted;
  appLine = dark ? const Color(0xFF454B56) : line;
}
