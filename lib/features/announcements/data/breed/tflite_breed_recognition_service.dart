import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as im;
import 'package:searching_for_pets/features/announcements/data/breed/breed_suggestion_picker.dart';
import 'package:searching_for_pets/features/announcements/domain/services/breed_recognition_service.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

/// Офлайн-распознавание породы моделью MobileNetV2 (ImageNet, квантованная).
///
/// Если файл модели не открылся, метод возвращает null и форма объявления
/// продолжает работать с ручным вводом.
class TfliteBreedRecognitionService extends BreedRecognitionService {
  static const _modelAsset = 'assets/models/mobilenet_v2_1.0_224_quant.tflite';
  static const _labelsAsset = 'assets/models/imagenet_labels.txt';

  Interpreter? _interpreter;
  List<String>? _labels;
  bool _broken = false;
  @override
  String? lastError;

  Future<void> _open() async {
    if (_broken || _interpreter != null) return;
    try {
      final raw = await rootBundle.loadString(_labelsAsset);
      _labels = [
        for (final line in raw.split(RegExp(r'\r?\n')))
          if (line.trim().isNotEmpty) line.trim(),
      ];
      if (_labels!.length < 1000) {
        throw StateError('Файл подписей повреждён: ${_labels!.length} строк');
      }
      final interpreter = await Interpreter.fromAsset(_modelAsset);
      interpreter.allocateTensors();
      _interpreter = interpreter;
      lastError = null;
      debugPrint(
        '[Порода] Модель загружена. классов=${_labels!.length}, '
        'вход=${interpreter.getInputTensor(0).shape}, '
        'выход=${interpreter.getOutputTensor(0).shape}',
      );
    } on Object catch (error, stackTrace) {
      _broken = true;
      lastError = error.toString();
      debugPrint('Модель породы не загрузилась: $error\n$stackTrace');
    }
  }

  @override
  Future<BreedSuggestion?> recognize(Uint8List imageBytes) async {
    await _open();
    final interpreter = _interpreter;
    final labels = _labels;
    if (interpreter == null || labels == null || labels.isEmpty) return null;
    try {
      final decoded = im.decodeImage(imageBytes);
      if (decoded == null) {
        debugPrint('[Порода] Не удалось прочитать фото');
        return null;
      }
      final resized = im.copyResize(
        decoded,
        width: 224,
        height: 224,
        interpolation: im.Interpolation.linear,
      );

      // Форма [1, 224, 224, 3], значения 0..255.
      final input = [
        [
          for (var y = 0; y < 224; y++)
            [
              for (var x = 0; x < 224; x++)
                [
                  resized.getPixel(x, y).r.toInt().clamp(0, 255),
                  resized.getPixel(x, y).g.toInt().clamp(0, 255),
                  resized.getPixel(x, y).b.toInt().clamp(0, 255),
                ],
            ],
        ],
      ];

      final output = [
        List<int>.filled(interpreter.getOutputTensor(0).numElements(), 0),
      ];
      // run сам оборачивает один вход; передаём тензор [1,224,224,3].
      interpreter.run(input, output);

      final flat = output.first;
      final params = interpreter.getOutputTensor(0).params;
      final scale = params.scale == 0 ? 1 / 255.0 : params.scale;
      final zeroPoint = params.zeroPoint;
      final scores = List<double>.generate(
        flat.length,
        (i) => (flat[i] - zeroPoint) * scale,
        growable: false,
      );
      // Квантованный MobileNet часто уже отдаёт вероятности; softmax
      // поверх них размазывает уверенность и ломает порог 0.08.
      final probs = _asProbabilities(scores);

      final ranked = <ScoredLabel>[
        for (var i = 0; i < probs.length && i < labels.length; i++)
          ScoredLabel(labels[i], probs[i]),
      ]..sort((a, b) => b.score.compareTo(a.score));

      final preview = ranked
          .take(5)
          .map((item) => '${item.label}:${(item.score * 100).round()}%')
          .join(', ');
      debugPrint('[Порода] топ: $preview');

      return suggestBreed(ranked);
    } on Object catch (error, stackTrace) {
      // Ошибка инференса ≠ сбой загрузки модели — не пишем в lastError.
      debugPrint('Порода не распознана: $error\n$stackTrace');
      return null;
    }
  }

  List<double> _asProbabilities(List<double> scores) {
    if (scores.isEmpty) return const [];
    var min = scores.first;
    var max = scores.first;
    var sum = 0.0;
    for (final value in scores) {
      if (value < min) min = value;
      if (value > max) max = value;
      sum += value;
    }
    final looksLikeProbs =
        min >= -1e-3 && max <= 1.0 + 1e-3 && sum > 0.5 && sum < 1.5;
    if (looksLikeProbs) {
      return sum == 1.0 ? scores : [for (final value in scores) value / sum];
    }
    return _softmax(scores);
  }

  List<double> _softmax(List<double> logits) {
    if (logits.isEmpty) return const [];
    var max = logits.first;
    for (final value in logits) {
      if (value > max) max = value;
    }
    final exps = [for (final value in logits) math.exp(value - max)];
    var sum = 0.0;
    for (final value in exps) {
      sum += value;
    }
    if (sum <= 0) return List<double>.filled(logits.length, 0);
    return [for (final value in exps) value / sum];
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}
