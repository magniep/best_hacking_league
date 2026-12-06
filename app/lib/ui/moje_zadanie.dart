import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../dane/urzadzenie.dart';
import '../dane/zegar.dart';
import '../logika/moje_zadanie.dart';
import 'components/task_frame.dart';
import 'zdarzenia_builder.dart';

/// Ramka na górze ekranu startowego: najbliższe zadanie tej osoby
/// („Przewieź paczkę…”, „Masz dyżur za 2 h”) albo „Brak zadań teraz”.
class MojeZadanie extends StatefulWidget {
  const MojeZadanie({super.key});

  @override
  State<MojeZadanie> createState() => _MojeZadanieState();
}

class _MojeZadanieState extends State<MojeZadanie> {
  Timer? _zegar;

  @override
  void initState() {
    super.initState();
    // „za 2 h” zmienia się z upływem czasu, więc odświeżamy co pół minuty.
    _zegar = Timer.periodic(const Duration(seconds: 30), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _zegar?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ja = context.read<Urzadzenie>().id;
    return ZdarzeniaBuilder(
      builder: (context, zdarzenia) {
        final zadanie = najblizszeZadanie(zdarzenia, autor: ja, teraz: context.watch<Zegar>().teraz());
        return TaskFrame(title: zadanie?.$1, description: zadanie?.$2);
      },
    );
  }
}
