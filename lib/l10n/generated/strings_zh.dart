// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'strings.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class StringsZh extends Strings {
  StringsZh([String locale = 'zh']) : super(locale);

  @override
  String get train => '训练';

  @override
  String get plans => '计划';

  @override
  String get me => '我的';

  @override
  String get example => '示例训练';

  @override
  String get demoInfo => '仅供体验，不会写入训练历史。';

  @override
  String get protected => '已恢复本机未完成的训练。示例不会更改这份记录。';

  @override
  String get upperLower => '上下肢二分化';

  @override
  String get ppl => '推拉腿三分化';

  @override
  String get bodyPart => '四分化训练';

  @override
  String get split4 => '胸、背、腿、肩臂';

  @override
  String get split3 => '推、拉、腿';

  @override
  String get split2 => '上肢、下肢';

  @override
  String get recommend4 => '建议每周 4 练';

  @override
  String get recommend3 => '建议每周 3 练';

  @override
  String get planSamples => '计划示例';

  @override
  String get planHint => '按训练日依次轮换，跨周也可以接着练。';

  @override
  String get upper => '上肢';

  @override
  String get lower => '下肢';

  @override
  String get upperFocus => '胸、背、肩、手臂';

  @override
  String get lowerFocus => '股四头肌、臀、大腿后侧';

  @override
  String get next => '下一次';

  @override
  String get resume => '继续训练';

  @override
  String get inProgress => '进行中';

  @override
  String get finish => '结束示例';

  @override
  String get minimize => '最小化训练';

  @override
  String get selectHint => '轻点动作，试试勾选和继续训练。';

  @override
  String get bench => '杠铃卧推';

  @override
  String get row => '坐姿划船';

  @override
  String get press => '坐姿哑铃肩上推举（中立握）';

  @override
  String get squat => '杠铃深蹲';

  @override
  String get hinge => '罗马尼亚硬拉';

  @override
  String get curl => '俯卧腿弯举';

  @override
  String get display => '显示偏好';

  @override
  String get language => '语言';

  @override
  String get appearance => '外观';

  @override
  String get system => '跟随系统';

  @override
  String get light => '浅色';

  @override
  String get dark => '深色';

  @override
  String get unit => '重量单位';

  @override
  String get dateFormat => '日期格式';

  @override
  String get preview => '显示示例';

  @override
  String get sessionOnly => '本次更改在退出应用后重置。';

  @override
  String get storageError => '暂时无法打开训练记录。为保护数据，已暂停写入。';

  @override
  String get retry => '重试';

  @override
  String progress(int done, int total) {
    return '已完成 $done / $total 个动作';
  }

  @override
  String reps(int count) {
    return '$count 次';
  }

  @override
  String get push => '推';

  @override
  String get pull => '拉';

  @override
  String get legs => '腿';

  @override
  String get chest => '胸';

  @override
  String get back => '背';

  @override
  String get arms => '肩臂';

  @override
  String get pushFocus => '胸、肩、肱三头肌';

  @override
  String get pullFocus => '背、肱二头肌';

  @override
  String get chestFocus => '胸大肌、胸小肌';

  @override
  String get backFocus => '背阔肌、斜方肌';

  @override
  String get armsFocus => '三角肌、肱二头肌、肱三头肌';

  @override
  String get armsNote => '今天先练肩，再交替完成弯举和臂屈伸';

  @override
  String get freeTraining => '自由训练';

  @override
  String get noPlan => '无计划';

  @override
  String get latPulldown => '高位下拉';

  @override
  String get tricepsExtension => '绳索臂屈伸';

  @override
  String get bicepsCurl => '哑铃弯举';

  @override
  String get lateralRaise => '哑铃侧平举';

  @override
  String get inclineBench => '上斜杠铃卧推';

  @override
  String get chestFly => '绳索夹胸';

  @override
  String get choosePlan => '切换计划';

  @override
  String get chooseVersion => '选择本次版本';

  @override
  String get repeatLast => '重复上次训练';

  @override
  String get noPrevious => '还没有完成过训练';

  @override
  String get noPlanHint => '从右上角加号开始自由训练，或在这里选择计划。';

  @override
  String get addTraining => '开始训练';

  @override
  String get planned => '按计划';

  @override
  String get manual => '手动选择';

  @override
  String get cancelTraining => '取消训练';

  @override
  String get cancelQuestion => '取消本次训练？';

  @override
  String get discardHint => '本次勾选将丢失，计划进度不变。';

  @override
  String get confirmCancel => '确认取消';

  @override
  String get continueEditing => '返回编辑';

  @override
  String get progressQuestion => '如何安排下一次训练？';

  @override
  String get keepProgress => '保留原进度';

  @override
  String get adjustProgress => '按本次调整';

  @override
  String get zeroHint => '勾选至少一个动作后可结束，也可以取消训练。';
}
