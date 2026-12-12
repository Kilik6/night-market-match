import 'package:flutter/material.dart';

/// 夜市配色，與網頁示範一致。
abstract final class NightColors {
  static const night = Color(0xFF16121F); // 夜空
  static const stall = Color(0xFF241B2E); // 攤位陰影
  static const card = Color(0xFF4A3F6E); // Q 版列表卡片底色（同首頁小格子）
  static const cardBorder = Color(0xFF6A5C92); // Q 版列表卡片外框
  static const lantern = Color(0xFFE8432F); // 紅燈籠
  static const glow = Color(0xFFFFB547); // 燈泡光
  static const paper = Color(0xFFFBF1DC); // 卡面、菜單紙
  static const ink = Color(0xFF2A1A14); // 紙上文字
  static const mist = Color(0xFFB9ADC7); // 夜色中的次要文字
  static const jade = Color(0xFF3FBF8F); // 配對成功
  static const matched = Color(0xFFDFF3E9);
}

/// 首頁立體按鈕的配色：face 是按鈕面，edge 是底下的厚邊。
abstract final class ChunkyColors {
  static const goldFace = Color(0xFFFFC21A);
  static const goldEdge = Color(0xFFC77800);
  static const goldInk = Color(0xFF5A2D00);
  static const blueFace = Color(0xFF5B8CFF);
  static const blueEdge = Color(0xFF2F56C9);
  static const greenFace = Color(0xFF3CCF8E);
  static const greenEdge = Color(0xFF1F9460);
  static const tileFace = Color(0xFF3A3470);
  static const tileEdge = Color(0xFF221E4D);
  static const tileIcon = Color(0xFFFFD23F);
}
