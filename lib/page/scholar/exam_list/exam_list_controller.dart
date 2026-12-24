import 'dart:async';

import 'package:get/get.dart';

import 'package:celechron/model/semester.dart';
import 'package:celechron/model/scholar.dart';
import 'package:celechron/model/exam.dart';

class ExamListController extends GetxController {
  final _scholar = Get.find<Rx<Scholar>>(tag: 'scholar');
  late final RxInt semesterIndex;
  final _durationToLastUpdate = Rxn<Duration>();
  Timer? _timer;
  Worker? _semesterWorker;

  ExamListController({required String initialName}) {
    semesterIndex = semesters.indexWhere((e) => e.name == initialName).obs;
  }

  Semester get semester => _scholar.value.semesters[semesterIndex.value];
  List<Semester> get semesters => _scholar.value.semesters;
  Duration? get durationToLastUpdate => _durationToLastUpdate.value;

  List<List<Exam>> get exams {
    semester.sortExams();
    final groupedExams = <String, List<Exam>>{};
    for (final exam in semester.exams) {
      groupedExams.putIfAbsent(_examDayKey(exam), () => []).add(exam);
    }
    return groupedExams.values.toList();
  }

  String _examDayKey(Exam exam) {
    if (exam.dateLabel != null) return 'label:${exam.dateLabel}';
    final date = exam.time[0];
    return 'date:${date.year}-${date.month}-${date.day}';
  }

  void _updateDuration() {
    final index = semesterIndex.value;
    final updatedAt = index >= 0 && index < semesters.length
        ? _scholar.value.timetableUpdatedAt[semesters[index].name]
        : null;
    final elapsed =
        updatedAt == null ? null : DateTime.now().difference(updatedAt);
    _durationToLastUpdate.value =
        elapsed != null && elapsed.isNegative ? Duration.zero : elapsed;
  }

  @override
  void onReady() {
    super.onReady();
    _updateDuration();
    _semesterWorker = ever(semesterIndex, (_) => _updateDuration());
    _timer =
        Timer.periodic(const Duration(seconds: 1), (_) => _updateDuration());
  }

  @override
  void onClose() {
    _timer?.cancel();
    _semesterWorker?.dispose();
    super.onClose();
  }
}
