import 'dart:typed_data';
import 'dart:ui' show Color;

import 'package:equatable/equatable.dart';

import '../domain/color_classifier.dart';
import '../domain/cube_validator.dart';
import '../domain/lbl_solver.dart';

enum SolverPhase { scanning, review, solution }

class RubikSolverState extends Equatable {
  const RubikSolverState({
    this.phase = SolverPhase.scanning,
    this.step = 0,
    this.samples = const [null, null, null, null, null, null],
    this.faceColors = const [],
    this.flatFaces = const [null, null, null, null, null, null],
    this.facelets = const [],
    this.validation = const CubeValidation(null),
    this.stages = const [],
    this.error,
  });

  final SolverPhase phase;

  /// Bước quét hiện tại (0..5) theo [scanOrder].
  final int step;

  /// Mẫu Lab 9 ô cho từng mặt, chỉ số theo U R F D L B.
  final List<List<Lab>?> samples;

  /// Màu hiển thị của 6 mặt (lấy từ ô tâm đã chụp).
  final List<Color> faceColors;

  /// Ảnh mặt phẳng đã nắn (PNG) của từng mặt, chỉ số U R F D L B.
  final List<Uint8List?> flatFaces;

  /// 54 ô sau khi nhận màu (chỉ số mặt), sửa được ở màn duyệt.
  final List<int> facelets;
  final CubeValidation validation;
  final List<SolveStage> stages;
  final String? error;

  RubikSolverState copyWith({
    SolverPhase? phase,
    int? step,
    List<List<Lab>?>? samples,
    List<Color>? faceColors,
    List<Uint8List?>? flatFaces,
    List<int>? facelets,
    CubeValidation? validation,
    List<SolveStage>? stages,
    String? error,
    bool clearError = false,
  }) =>
      RubikSolverState(
        phase: phase ?? this.phase,
        step: step ?? this.step,
        samples: samples ?? this.samples,
        faceColors: faceColors ?? this.faceColors,
        flatFaces: flatFaces ?? this.flatFaces,
        facelets: facelets ?? this.facelets,
        validation: validation ?? this.validation,
        stages: stages ?? this.stages,
        error: clearError ? null : (error ?? this.error),
      );

  @override
  List<Object?> get props => [phase, step, samples, faceColors, flatFaces, facelets, validation.error, stages, error];
}
