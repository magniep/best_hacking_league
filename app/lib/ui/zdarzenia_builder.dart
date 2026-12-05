import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../dane/magazyn_zdarzen.dart';
import '../dane/zdarzenie.dart';

/// Buduje widget z aktualnej listy zdarzeń i przebudowuje go po każdej
/// zmianie w magazynie (zapis z formularza, synchronizacja).
class ZdarzeniaBuilder extends StatefulWidget {
  const ZdarzeniaBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, List<Zdarzenie> zdarzenia) builder;

  @override
  State<ZdarzeniaBuilder> createState() => _ZdarzeniaBuilderState();
}

class _ZdarzeniaBuilderState extends State<ZdarzeniaBuilder> {
  late final MagazynZdarzen _magazyn;
  StreamSubscription<void>? _subskrypcja;
  List<Zdarzenie> _zdarzenia = const [];

  @override
  void initState() {
    super.initState();
    _magazyn = context.read<MagazynZdarzen>();
    _subskrypcja = _magazyn.zmiany.listen((_) => _wczytaj());
    _wczytaj();
  }

  Future<void> _wczytaj() async {
    final zdarzenia = await _magazyn.wszystkie();
    if (mounted) setState(() => _zdarzenia = zdarzenia);
  }

  @override
  void dispose() {
    _subskrypcja?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _zdarzenia);
}
