import 'package:flutter/material.dart';
import 'package:learnflutter/features/matix/demos/cylinder_demo.dart';
import 'package:learnflutter/features/matix/demos/fold_demo.dart';
import 'package:learnflutter/features/matix/demos/rubik_demo.dart';
import 'package:learnflutter/features/matix/demos/tag_sphere_demo.dart';
import 'package:learnflutter/features/matix/demos/tesseract_demo.dart';

class MatrixAdvancedScreen extends StatelessWidget {
  const MatrixAdvancedScreen({super.key});

  static const _demos = <(String, Widget)>[
    ('Rubik', RubikDemo()),
    ('Khối 4D', TesseractDemo()),
    ('Quả cầu chữ', TagSphereDemo()),
    ('Vòng quay', CylinderDemo()),
    ('Gấp bản đồ', FoldDemo()),
  ];

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: _demos.length,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Matrix nâng cao'),
            bottom: TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [for (final (title, _) in _demos) Tab(text: title)],
            ),
          ),
          body: SafeArea(
            child: TabBarView(
              // Horizontal drags belong to the demos.
              physics: const NeverScrollableScrollPhysics(),
              children: [for (final (_, demo) in _demos) demo],
            ),
          ),
        ),
      );
}
