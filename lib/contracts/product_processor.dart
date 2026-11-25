import 'dart:io';
import 'package:flutter/material.dart';
import '../models/scan_result.dart';

/// Interfaccia base per ogni tipologia di prodotto
abstract class ProductProcessor<T> {
  // Nome della categoria (es. 'VideoLog', 'FoodCheck')
  String get categoryName;

  // Colore primario della UI specifica
  Color get themeColor;

  // Pipeline di analisi: riceve i dati grezzi e restituisce il risultato tipizzato
  Future<ScanResult<T>> process({
    String? barcode,
    String? ocrText,
    File? image,
  });

  // Metodo per costruire il widget del risultato specifico
  Widget buildResultCard(T data);
}
