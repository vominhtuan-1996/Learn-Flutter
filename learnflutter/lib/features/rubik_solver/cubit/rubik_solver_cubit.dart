import 'dart:typed_data';
import 'dart:ui' show Color;

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/color_classifier.dart';
import '../domain/cube.dart';
import '../domain/cube_validator.dart';
import '../domain/lbl_solver.dart';
import 'rubik_solver_state.dart';

/// Thứ tự quét và hướng cầm khối để ma trận chụp được khớp thẳng chỉ số facelet (spec mục 3).
const scanOrder = [
  (face: Face.F, top: Face.U, hint: 'Mặt TRƯỚC hướng vào camera, mặt TRÊN ở phía trên'),
  (face: Face.R, top: Face.U, hint: 'Xoay khối sang trái 1 lần: mặt PHẢI vào camera, mặt TRÊN vẫn ở trên'),
  (face: Face.B, top: Face.U, hint: 'Xoay tiếp sang trái: mặt SAU vào camera'),
  (face: Face.L, top: Face.U, hint: 'Xoay tiếp sang trái: mặt TRÁI vào camera'),
  (
    face: Face.U,
    top: Face.B,
    hint: 'Đưa mặt TRƯỚC về phía bạn, nghiêng khối về phía camera: mặt TRÊN vào camera, mặt SAU ở phía trên ảnh'
  ),
  (face: Face.D, top: Face.F, hint: 'Nghiêng ngược lại qua phía kia: mặt DƯỚI vào camera, mặt TRƯỚC ở phía trên ảnh'),
];

class RubikSolverCubit extends Cubit<RubikSolverState> {
  RubikSolverCubit() : super(const RubikSolverState());

  void captureFace(List<Lab> cells, Color centerColor, [Uint8List? flatPng]) {
    final face = scanOrder[state.step].face.index;
    final samples = [...state.samples]..[face] = cells;
    final colors = state.faceColors.length == 6 ? [...state.faceColors] : List.filled(6, const Color(0xFF888888));
    colors[face] = centerColor;
    final flats = [...state.flatFaces]..[face] = flatPng;
    if (state.step < 5) {
      emit(state.copyWith(
          samples: samples, faceColors: colors, flatFaces: flats, step: state.step + 1, clearError: true));
    } else {
      emit(state.copyWith(samples: samples, faceColors: colors, flatFaces: flats));
      _finishScan();
    }
  }

  void back() {
    if (state.phase == SolverPhase.scanning && state.step > 0) {
      emit(state.copyWith(step: state.step - 1));
    } else if (state.phase != SolverPhase.scanning) {
      emit(state.copyWith(phase: SolverPhase.scanning, step: 5, clearError: true));
    }
  }

  void _finishScan() {
    final all = [for (final s in state.samples) ...s!];
    final raw = classifyFacelets(all);
    final fixed = _fixUpDownRotation(raw);
    emit(state.copyWith(phase: SolverPhase.review, facelets: fixed, validation: validateCube(Cube(fixed))));
  }

  /// Mặt U và D hay bị cầm lệch khi chụp: thử 16 tổ hợp xoay, lấy tổ hợp làm khối hợp lệ.
  // ponytail: chỉ thử U/D; 4 mặt bên đã có hướng dẫn "mặt TRÊN ở phía trên" nên ít lệch.
  List<int> _fixUpDownRotation(List<int> f) {
    if (validateCube(Cube(f)).ok) return f;
    for (var u = 0; u < 4; u++) {
      for (var d = 0; d < 4; d++) {
        final cand = [...f];
        cand.setRange(0, 9, rot90(f.sublist(0, 9), u));
        cand.setRange(27, 36, rot90(f.sublist(27, 36), d));
        if (validateCube(Cube(cand)).ok) return cand;
      }
    }
    return f;
  }

  /// Chạm vào ô ở màn duyệt để đổi sang màu kế tiếp (ô tâm cố định).
  void cycleColor(int i) {
    if (i % 9 == 4) return;
    final f = [...state.facelets]..[i] = (state.facelets[i] + 1) % 6;
    emit(state.copyWith(facelets: f, validation: validateCube(Cube(f)), clearError: true));
  }

  void solve() {
    if (!state.validation.ok) return;
    try {
      // ~10 ms (đo trong test) nên chạy thẳng trên luồng UI, không cần isolate.
      final stages = solveLayerByLayer(Cube(state.facelets));
      emit(state.copyWith(phase: SolverPhase.solution, stages: stages, clearError: true));
    } on StateError catch (e) {
      emit(state.copyWith(error: e.message));
    }
  }

  void restart() => emit(const RubikSolverState());
}
