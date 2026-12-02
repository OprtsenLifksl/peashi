import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:lunar/lunar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:aurora_palette/aurora_palette.dart';

void main() {
  runApp(const WorkHoursApp());
}

const String _prefsKey = 'work_records_v1';
const String _prefsCheckedIn = 'checked_in_v1';
const String _prefsSalary = 'salary_settings_v1';
const String _prefsRoundness = 'bubble_roundness';
const String _prefsChartType = 'chart_type';
const String _prefsChartSwap = 'chart_swap_axes';
const String _prefsCalendarMode = 'calendar_display_mode';
const String _prefsCalendarView = 'calendar_view_mode';
const String _prefsUsername = 'username';
const String _prefsAvatarColor = 'avatar_color';
const String _prefsAvatarIcon = 'avatar_icon';
const String _prefsLightBg = 'color_light_bg';
const String _prefsLightAccent = 'color_light_accent';
const String _prefsDarkBg = 'color_dark_bg';
const String _prefsDarkAccent = 'color_dark_accent';
const String _prefsHolidayColor = 'color_holiday';
const String _prefsBubbleColor = 'color_bubble';
const String _prefsBubbleTextColor = 'color_bubble_text';
const String _prefsFontColor = 'color_font';
const String _prefsCellBorderColor = 'color_cell_border';
const String _prefsBubbleSize = 'bubble_size';
const String _prefsBubbleFontSize = 'bubble_font_size';
const String _prefsBubbleShape = 'bubble_shape';
const String _prefsCellBorderWidth = 'cell_border_width';
const String _prefsShowCellBorder = 'show_cell_border';
const String _prefsGoal = 'goal_v1';
const String _prefsWebDav = 'webdav_settings_v1';
const String _prefsFontScale = 'font_scale';
const String _prefsBarHeight = 'bottom_bar_height';
const String _prefsBarIcon = 'bottom_bar_icon_size';
const String _prefsThemeMode = 'theme_mode';
const String _appVersion = 'v1.36.0';

/// Pea时 品牌主题：豌豆绿主色 + 柔和浅绿灰底；深色模式使用低饱和森林绿。
const Color _defaultLightBg = Color(0xFFF4F7F3);
const Color _defaultLightAccent = Color(0xFF2E8B4E);
const Color _defaultDarkBg = Color(0xFF101A14);
const Color _defaultDarkAccent = Color(0xFF83D69A);

/// 日历卡片上节假日文字的默认颜色（法定节假日的日期数字 + 节日/节气名）。
// 日历卡片上节假日文字的默认颜色：紫色（配 Pea时 日历的节日紫）。
const Color _defaultHolidayColor = Color(0xFF8E24AA);

/// 节假日文字颜色的预设。
const List<Color> _holidayPresets = [
  Color(0xFFE53935),
  Color(0xFFD32F2F),
  Color(0xFFFF5722),
  Color(0xFFF57C00),
  Color(0xFFE91E63),
  Color(0xFF9C27B0),
  Color(0xFF7B1FA2),
  Color(0xFF1976D2),
];

const List<String> _weekdayNames = ['一', '二', '三', '四', '五', '六', '日'];

const List<IconData> _avatarIcons = [
  Icons.person,
  Icons.face,
  Icons.star,
  Icons.favorite,
  Icons.bolt,
  Icons.pets,
  Icons.music_note,
  Icons.sports_esports,
];

const List<Color> _avatarColors = [
  Color(0xFF22C55E),
  Color(0xFF3B82F6),
  Color(0xFF8B5CF6),
  Color(0xFFEC4899),
  Color(0xFFF97316),
  Color(0xFFEF4444),
  Color(0xFF14B8A6),
  Color(0xFFF59E0B),
];

const List<Color> _accentPresets = [
  Color(0xFF22C55E),
  Color(0xFF10B981),
  Color(0xFF14B8A6),
  Color(0xFF3B82F6),
  Color(0xFF8B5CF6),
  Color(0xFFEC4899),
  Color(0xFFF97316),
  Color(0xFFEF4444),
  Color(0xFFF59E0B),
  Color(0xFF6B7280),
];

const List<Color> _lightBgPresets = [
  Color(0xFFF5F5F5),
  Color(0xFFFFFFFF),
  Color(0xFFEFF6FF),
  Color(0xFFECFDF5),
  Color(0xFFFEF3C7),
  Color(0xFFFDF2F8),
  Color(0xFFF5F3FF),
  Color(0xFFFFF7ED),
];

const List<Color> _darkBgPresets = [
  Color(0xFF000000),
  Color(0xFF0F172A),
  Color(0xFF111827),
  Color(0xFF1C1917),
  Color(0xFF0C1A12),
  Color(0xFF1E1B4B),
  Color(0xFF111111),
  Color(0xFF18181B),
];

String _dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String _fmtHours(double h) =>
    h == h.truncateToDouble() ? h.toInt().toString() : h.toString();

/// 金额短格式（日历收入 chip 用）：整数不带小数，有零钱保留两位。
String _moneyShort(double v) =>
    v == v.truncateToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);

/// 记录副标题：班次 · 请假 · 地点 · 计件 · 备注。
String _recordDetail(WorkRecord r) {
  final parts = <String>[];
  if (r.shift.isNotEmpty) parts.add(r.shift);
  if (r.leaveHours > 0) parts.add('请假${_fmtHours(r.leaveHours)}h');
  if (r.otHours > 0) parts.add('加班${_fmtHours(r.otHours)}h');
  if (r.compLeave) parts.add('调休');
  if (r.dayDeduction > 0) parts.add('扣费${_fmtHours(r.dayDeduction)}元');
  if (r.daySubsidy > 0) parts.add('补贴${_fmtHours(r.daySubsidy)}元');
  if (r.location.isNotEmpty) parts.add(r.location);
  if (r.pieces > 0) {
    parts.add(
      r.pieceRate > 0
          ? '计件${_fmtHours(r.pieces)}件×¥${_fmtHours(r.pieceRate)}'
          : '计件${_fmtHours(r.pieces)}件',
    );
  }
  if (r.note.isNotEmpty) parts.add(r.note);
  return parts.join(' · ');
}

/// 记录右侧：工时 / 请假 / 已记录。
String _recordTrailing(WorkRecord r) {
  if (r.hours > 0) return '${_fmtHours(r.hours)} 小时';
  if (r.leaveHours > 0) return '请假${_fmtHours(r.leaveHours)}h';
  return '已记录';
}

/// 2026 年放假安排（国务院办公厅国办发明电〔2025〕7号，2025-11-04）。
/// 放假期间每一天都显示节日名；其中 13 天是法定节假日（300% 工资，
/// 节假日加班按节假日费率算），其余放假日是调休形成的休息日；
/// 6 个调休上班日是周末变工作日，按平时算。
const Map<String, String> _holidayName = {
  // 元旦 1/1–1/3
  '2026-01-01': '元旦',
  '2026-01-02': '元旦',
  '2026-01-03': '元旦',
  // 春节 2/15–2/23
  '2026-02-15': '春节',
  '2026-02-16': '春节',
  '2026-02-17': '春节',
  '2026-02-18': '春节',
  '2026-02-19': '春节',
  '2026-02-20': '春节',
  '2026-02-21': '春节',
  '2026-02-22': '春节',
  '2026-02-23': '春节',
  // 清明 4/4–4/6
  '2026-04-04': '清明',
  '2026-04-05': '清明',
  '2026-04-06': '清明',
  // 劳动节 5/1–5/5
  '2026-05-01': '劳动节',
  '2026-05-02': '劳动节',
  '2026-05-03': '劳动节',
  '2026-05-04': '劳动节',
  '2026-05-05': '劳动节',
  // 端午 6/19–6/21
  '2026-06-19': '端午',
  '2026-06-20': '端午',
  '2026-06-21': '端午',
  // 中秋 9/25–9/27
  '2026-09-25': '中秋',
  '2026-09-26': '中秋',
  '2026-09-27': '中秋',
  // 国庆 10/1–10/7
  '2026-10-01': '国庆',
  '2026-10-02': '国庆',
  '2026-10-03': '国庆',
  '2026-10-04': '国庆',
  '2026-10-05': '国庆',
  '2026-10-06': '国庆',
  '2026-10-07': '国庆',
};

/// 13 天法定节假日（300%）。
const Set<String> _statutoryDays = {
  '2026-01-01',
  '2026-02-16',
  '2026-02-17',
  '2026-02-18',
  '2026-02-19',
  '2026-04-05',
  '2026-05-01',
  '2026-05-02',
  '2026-06-19',
  '2026-09-25',
  '2026-10-01',
  '2026-10-02',
  '2026-10-03',
};

/// 6 个调休上班日（周末变工作日）。
const Set<String> _makeupWorkdays = {
  '2026-01-04',
  '2026-02-14',
  '2026-02-28',
  '2026-05-09',
  '2026-09-20',
  '2026-10-10',
};

String? _holidayOf(DateTime d) => _holidayName[_dateKey(d)];

bool _isStatutory(DateTime d) => _statutoryDays.contains(_dateKey(d));

bool _isMakeupWorkday(DateTime d) => _makeupWorkdays.contains(_dateKey(d));

/// 农历/节日标签缓存：农历数据不变，算一次一直用。
final Map<String, ({String label, bool isFestival})> _dayLabelCache = {};

/// 当天格子里的第二行：节日/节气名优先（紫色），否则农历日（灰色）。
/// 节日取阳历节日、阴历节日、其他节日；节气按北京时间的官方日期
/// （如芒种 6/5、夏至 6/21，lunar 库与官方一致）。
({String label, bool isFestival}) _dayLabel(DateTime d) {
  final key = _dateKey(d);
  final cached = _dayLabelCache[key];
  if (cached != null) return cached;
  final lunar = Lunar.fromDate(d);
  final solar = Solar.fromDate(d);
  final fests = <String>[];
  fests.addAll(solar.getFestivals());
  fests.addAll(lunar.getFestivals());
  fests.addAll(lunar.getOtherFestivals());
  final ({String label, bool isFestival}) result;
  if (fests.isNotEmpty) {
    result = (label: fests.first, isFestival: true);
  } else {
    final jq = lunar.getPrevJieQi(true);
    if (jq.getSolar().toYmd() == key) {
      result = (label: jq.getName(), isFestival: true);
    } else {
      result = (label: lunar.getDayInChinese(), isFestival: false);
    }
  }
  _dayLabelCache[key] = result;
  return result;
}

/// 一天的工时分类（供薪资汇总与每日收入共用）：
/// 返回（平时正班小时，平时加班小时，周末加班小时，节假日加班小时，计件收入）。
/// 法定节假日当天全部工时按节假日加班；放假休息日与周末按周末加班；
/// 调休上班日按平时算。
(double, double, double, double, double) _classifyDay(
  DateTime date,
  WorkRecord? r,
  SalarySettings s,
) {
  final hours = r?.hours ?? 0;
  double regH = 0, otWdH = 0, otWeH = 0, otHolH = 0;
  if (hours > 0) {
    final isStatutory = _isStatutory(date);
    final isBreakRest = _holidayOf(date) != null && !isStatutory;
    final isMakeup = _isMakeupWorkday(date);
    final isWeekend =
        (date.weekday == DateTime.saturday ||
            date.weekday == DateTime.sunday) &&
        !isMakeup;
    if (isStatutory) {
      otHolH = hours;
    } else if (isBreakRest || isWeekend) {
      otWeH = hours;
    } else {
      regH = math.min(hours, s.regularHours);
      otWdH = math.max(0, hours - s.regularHours);
    }
  }
  // 当天另外记的加班小时（不用算进工时里），按平时加班算。
  if ((r?.otHours ?? 0) > 0) otWdH += r!.otHours;
  return (regH, otWdH, otWeH, otHolH, r?.pieceIncome ?? 0);
}

/// Y 轴刻度：数据 ≤14 小时时固定 0,2,4,6,8,10,12,14；超出时自动取整步长。
List<double> _niceTicks(double maxV) {
  if (maxV <= 14) return [0, 2, 4, 6, 8, 10, 12, 14];
  final rawStep = maxV / 7;
  final mag = math.pow(10, (math.log(rawStep) / math.ln10).floor()).toDouble();
  final norm = rawStep / mag;
  final step =
      (norm <= 1
          ? 1
          : norm <= 2
          ? 2
          : norm <= 5
          ? 5
          : 10) *
      mag;
  final count = (maxV / step).ceil();
  return List<double>.generate(count + 1, (i) => i * step);
}

/// 在给定背景上选对比度更高的文字色（白或深灰）。
Color _bestOnColor(Color bg) {
  double contrast(Color a, Color b) {
    final l1 = a.computeLuminance(), l2 = b.computeLuminance();
    final hi = math.max(l1, l2), lo = math.min(l1, l2);
    return (hi + 0.05) / (lo + 0.05);
  }

  return contrast(bg, Colors.white) >= contrast(bg, const Color(0xFF111111))
      ? Colors.white
      : const Color(0xFF111111);
}

/// MD3 字体排版（mobile-android-design 技能 · Theming 一节）：
/// Google Sans + Material 3 字阶。Google Sans 只含拉丁字母与数字，
/// 中文自动回落系统字体；字重 400/500/700 对应 Regular/Medium/Bold。
TextTheme _md3TextTheme() {
  const family = 'GoogleSans';
  return const TextTheme(
    displayLarge: TextStyle(fontFamily: family, fontSize: 57, height: 64 / 57),
    displayMedium: TextStyle(fontFamily: family, fontSize: 45, height: 52 / 45),
    displaySmall: TextStyle(fontFamily: family, fontSize: 36, height: 44 / 36),
    headlineLarge: TextStyle(fontFamily: family, fontSize: 32, height: 40 / 32),
    headlineMedium: TextStyle(
      fontFamily: family,
      fontSize: 28,
      height: 36 / 28,
    ),
    headlineSmall: TextStyle(fontFamily: family, fontSize: 24, height: 32 / 24),
    titleLarge: TextStyle(fontFamily: family, fontSize: 22, height: 28 / 22),
    titleMedium: TextStyle(
      fontFamily: family,
      fontSize: 16,
      height: 24 / 16,
      fontWeight: FontWeight.w500,
    ),
    titleSmall: TextStyle(
      fontFamily: family,
      fontSize: 14,
      height: 20 / 14,
      fontWeight: FontWeight.w500,
    ),
    bodyLarge: TextStyle(fontFamily: family, fontSize: 16, height: 24 / 16),
    bodyMedium: TextStyle(fontFamily: family, fontSize: 14, height: 20 / 14),
    bodySmall: TextStyle(fontFamily: family, fontSize: 12, height: 16 / 12),
    labelLarge: TextStyle(
      fontFamily: family,
      fontSize: 14,
      height: 20 / 14,
      fontWeight: FontWeight.w500,
    ),
    labelMedium: TextStyle(
      fontFamily: family,
      fontSize: 12,
      height: 16 / 12,
      fontWeight: FontWeight.w500,
    ),
    labelSmall: TextStyle(
      fontFamily: family,
      fontSize: 11,
      height: 16 / 11,
      fontWeight: FontWeight.w500,
    ),
  );
}

/// 按背景色与强调色派生整套配色。
ColorScheme _schemeFor({
  required bool dark,
  required Color bg,
  required Color accent,
  Color? fontColor,
}) {
  final onPrimary = _bestOnColor(accent);
  // App 字体主颜色：设了就用它做主文字色，没设按背景自动取白/黑。
  final onSurface = fontColor ?? _bestOnColor(bg);
  // 次要文字色按明暗取（以前按 onSurface 是不是白色取，设了主颜色后
  // 那个判断会错，改成按明暗）。
  final onVariant = dark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);
  final surface = Color.lerp(bg, dark ? Colors.black : Colors.white, 0.55)!;
  final surfaceHighest = dark
      ? Color.lerp(bg, Colors.white, 0.08)!
      : Color.lerp(bg, Colors.black, 0.07)!;
  // MD3 日历页（v24）用到的色阶：surfaceContainerLow 是 surface 与 bg
  // 之间的中间调（日历面板/记录卡片底色）；errorContainer 用标准 M3
  // 柔和红（收入小胶囊），避免默认回落到强烈的 error 色。
  final surfaceLow = Color.lerp(surface, bg, 0.5)!;
  final errorContainer = dark
      ? const Color(0xFF8C1D18)
      : const Color(0xFFF9DEDC);
  final onErrorContainer = dark
      ? const Color(0xFFF2B8B5)
      : const Color(0xFF410E0B);
  final container = dark
      ? Color.lerp(accent, Colors.black, 0.72)!
      : Color.lerp(accent, Colors.white, 0.82)!;
  final onContainer = dark
      ? Color.lerp(accent, Colors.white, 0.82)!
      : Color.lerp(accent, Colors.black, 0.55)!;
  final secondary = dark
      ? Color.lerp(accent, Colors.white, 0.18)!
      : Color.lerp(accent, Colors.black, 0.15)!;
  final outline = dark
      ? Color.lerp(bg, Colors.white, 0.14)!
      : Color.lerp(bg, Colors.black, 0.12)!;
  return ColorScheme(
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: accent,
    onPrimary: onPrimary,
    primaryContainer: container,
    onPrimaryContainer: onContainer,
    secondary: secondary,
    onSecondary: _bestOnColor(secondary),
    secondaryContainer: container,
    onSecondaryContainer: onContainer,
    error: dark ? const Color(0xFFF2B8B5) : const Color(0xFFB3261E),
    onError: dark ? const Color(0xFF601410) : Colors.white,
    errorContainer: errorContainer,
    onErrorContainer: onErrorContainer,
    surface: surface,
    onSurface: onSurface,
    onSurfaceVariant: onVariant,
    surfaceContainerHighest: surfaceHighest,
    surfaceContainer: bg,
    surfaceContainerLow: surfaceLow,
    outlineVariant: outline,
  );
}

Color? _colorFromInt(dynamic v) => v is int ? Color(v) : null;

/// 全应用统一的 Material Design 3 组件主题。
/// 页面原有的业务布局与液态玻璃底栏不在这里改动；这里统一卡片、表单、
/// 弹窗、按钮、菜单、进度与分隔线，让五个主页面和各个编辑子页面保持一致。
ThemeData _md3Theme(ColorScheme scheme, Color background) {
  final isDark = scheme.brightness == Brightness.dark;
  final outline = scheme.outlineVariant.withValues(alpha: isDark ? 0.42 : 0.58);
  final roundedShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(20),
  );
  final inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide(color: outline),
  );

  return ThemeData(
    useMaterial3: true,
    fontFamily: 'GoogleSans',
    textTheme: _md3TextTheme(),
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    visualDensity: VisualDensity.standard,
    splashFactory: InkSparkle.splashFactory,
    datePickerTheme: _datePickerTheme(scheme),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: _md3TextTheme().titleLarge?.copyWith(
        color: scheme.onSurface,
        fontWeight: FontWeight.w700,
      ),
    ),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: roundedShape,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerHighest.withValues(
        alpha: isDark ? 0.42 : 0.62,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.primary, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.error, width: 1.8),
      ),
      labelStyle: TextStyle(color: scheme.onSurfaceVariant),
      hintStyle: TextStyle(
        color: scheme.onSurfaceVariant.withValues(alpha: 0.72),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: scheme.secondaryContainer,
        foregroundColor: scheme.onSecondaryContainer,
        minimumSize: const Size(64, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 46),
        side: BorderSide(color: outline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: scheme.onSurfaceVariant,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: scheme.surfaceContainerHighest,
      selectedColor: scheme.secondaryContainer,
      disabledColor: scheme.surfaceContainerLow,
      secondarySelectedColor: scheme.secondaryContainer,
      labelStyle: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
      secondaryLabelStyle: TextStyle(color: scheme.onSecondaryContainer),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      side: BorderSide.none,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerHigh,
      surfaceTintColor: Colors.transparent,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      titleTextStyle: _md3TextTheme().headlineSmall?.copyWith(
        color: scheme.onSurface,
        fontWeight: FontWeight.w700,
      ),
      contentTextStyle: _md3TextTheme().bodyMedium?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: scheme.outlineVariant,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.inverseSurface,
      contentTextStyle: TextStyle(color: scheme.onInverseSurface),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: scheme.onSurfaceVariant,
      textColor: scheme.onSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
    ),
    dividerTheme: DividerThemeData(color: outline, thickness: 1, space: 1),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: scheme.primary,
      linearTrackColor: scheme.primaryContainer,
      circularTrackColor: scheme.primaryContainer,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: scheme.surfaceContainerHigh,
      surfaceTintColor: Colors.transparent,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primaryContainer,
      foregroundColor: scheme.onPrimaryContainer,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
  );
}

/// 日期选择器主题（MD3 大圆角 + 主色顶栏，中文由 flutter_localizations 提供）。
DatePickerThemeData _datePickerTheme(ColorScheme scheme) {
  return DatePickerThemeData(
    backgroundColor: scheme.surfaceContainerHigh,
    headerBackgroundColor: scheme.primary,
    headerForegroundColor: scheme.onPrimary,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) return scheme.primary;
      return null;
    }),
    dayForegroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) return scheme.onPrimary;
      return null;
    }),
    todayBackgroundColor: WidgetStateProperty.all(scheme.primaryContainer),
    todayForegroundColor: WidgetStateProperty.all(scheme.onPrimaryContainer),
    yearBackgroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) return scheme.primary;
      return null;
    }),
    yearForegroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) return scheme.onPrimary;
      return null;
    }),
    cancelButtonStyle: TextButton.styleFrom(foregroundColor: scheme.primary),
    confirmButtonStyle: TextButton.styleFrom(foregroundColor: scheme.primary),
  );
}

Future<String> _avatarFilePath() async {
  final dir = await getApplicationDocumentsDirectory();
  return '${dir.path}/avatar.jpg';
}

/// 一条日期记录：工时、备注、班次、请假、地点、计件。
/// shift：''=无，'白班'/'夜班'，或其他自定义班次名。
/// leaveHours：当天请假小时数，0=不请假。
/// pieces/pieceRate：当天计件数量与单价（元/件），0=不计件。
class WorkRecord {
  final double hours;
  final String note;
  final String shift;
  final double leaveHours;
  final String location;
  final double pieces;
  final double pieceRate;
  // 当天加班小时（另外算，不用算进上面的工时里）、调休、当天扣费、当天补贴。
  final double otHours;
  final bool compLeave;
  final double dayDeduction;
  final double daySubsidy;

  const WorkRecord({
    required this.hours,
    this.note = '',
    this.shift = '',
    this.leaveHours = 0,
    this.location = '',
    this.pieces = 0,
    this.pieceRate = 0,
    this.otHours = 0,
    this.compLeave = false,
    this.dayDeduction = 0,
    this.daySubsidy = 0,
  });

  Map<String, dynamic> toJson() => {
    'hours': hours,
    'note': note,
    'shift': shift,
    'leaveHours': leaveHours,
    'location': location,
    'pieces': pieces,
    'pieceRate': pieceRate,
    'otHours': otHours,
    'compLeave': compLeave,
    'dayDeduction': dayDeduction,
    'daySubsidy': daySubsidy,
  };

  factory WorkRecord.fromJson(Map<String, dynamic> json) {
    return WorkRecord(
      hours: (json['hours'] as num).toDouble(),
      note: json['note'] as String? ?? '',
      shift: json['shift'] as String? ?? '',
      leaveHours: (json['leaveHours'] as num?)?.toDouble() ?? 0,
      location: json['location'] as String? ?? '',
      pieces: (json['pieces'] as num?)?.toDouble() ?? 0,
      pieceRate: (json['pieceRate'] as num?)?.toDouble() ?? 0,
      otHours: (json['otHours'] as num?)?.toDouble() ?? 0,
      compLeave: json['compLeave'] as bool? ?? false,
      dayDeduction: (json['dayDeduction'] as num?)?.toDouble() ?? 0,
      daySubsidy: (json['daySubsidy'] as num?)?.toDouble() ?? 0,
    );
  }

  WorkRecord copyWith({
    double? hours,
    String? note,
    String? shift,
    double? leaveHours,
    String? location,
    double? pieces,
    double? pieceRate,
    double? otHours,
    bool? compLeave,
    double? dayDeduction,
    double? daySubsidy,
  }) {
    return WorkRecord(
      hours: hours ?? this.hours,
      note: note ?? this.note,
      shift: shift ?? this.shift,
      leaveHours: leaveHours ?? this.leaveHours,
      location: location ?? this.location,
      pieces: pieces ?? this.pieces,
      pieceRate: pieceRate ?? this.pieceRate,
      otHours: otHours ?? this.otHours,
      compLeave: compLeave ?? this.compLeave,
      dayDeduction: dayDeduction ?? this.dayDeduction,
      daySubsidy: daySubsidy ?? this.daySubsidy,
    );
  }

  /// 当天计件收入。
  double get pieceIncome => pieces * pieceRate;
}

/// 方案（图二）：基本底薪、入账日期、平时时长、正班时薪、
/// 加班费率、补贴/扣款、记录弹窗控制、薪资模式。全部存在 salary_settings_v1。
/// salaryMode：'hourly'=时薪（正班按小时算），'fixed'=固定月薪（正班直接发底薪）。
/// 自定义扣费项目（方案页“更多设置”）：名字 + 扣法（比率/固定数）+ 值。
/// 比率是按税前总收入的百分比（0.08 = 8%），固定数是每月扣多少。
class DeductionItem {
  final String name;
  final String mode; // 'ratio' 比率，'fixed' 固定数
  final double value;

  const DeductionItem({
    required this.name,
    this.mode = 'ratio',
    this.value = 0,
  });

  Map<String, dynamic> toJson() => {'name': name, 'mode': mode, 'value': value};

  factory DeductionItem.fromJson(Map<String, dynamic> json) {
    return DeductionItem(
      name: (json['name'] as String?) ?? '',
      mode: (json['mode'] as String?) ?? 'ratio',
      value: (json['value'] as num?)?.toDouble() ?? 0,
    );
  }

  DeductionItem copyWith({String? name, String? mode, double? value}) {
    return DeductionItem(
      name: name ?? this.name,
      mode: mode ?? this.mode,
      value: value ?? this.value,
    );
  }
}

class SalarySettings {
  final double baseSalary;
  final int payDay;
  final double regularHours;
  final double regularRate;
  final double otWeekday;
  final double otWeekend;
  final double otHoliday;
  final double subsidy;
  final double deduction;
  final bool showShift;
  final bool showLocation;
  final String salaryMode;
  // 试用期：0 = 没有试用期；转正日期是试用期结束、转正的那天。
  final int trialMonths;
  final double trialDailyHours; // 0 = 跟正班工时一样
  final double trialBaseSalary; // 0 = 跟正班底薪一样
  final String? regularDate; // 'yyyy-MM-dd'，null = 没填
  final String salaryCurrency; // 货币代码，如 CNY/USD/CAD
  final List<DeductionItem> deductions; // 自定义扣费项目

  const SalarySettings({
    this.baseSalary = 3200,
    this.payDay = 31,
    this.regularHours = 8,
    this.regularRate = 0,
    this.otWeekday = 23,
    this.otWeekend = 32,
    this.otHoliday = 48,
    this.subsidy = 0,
    this.deduction = 0,
    this.showShift = true,
    this.showLocation = true,
    this.salaryMode = 'hourly',
    this.trialMonths = 0,
    this.trialDailyHours = 0,
    this.trialBaseSalary = 0,
    this.regularDate,
    this.salaryCurrency = 'CNY',
    this.deductions = const [],
  });

  /// 转正日期（解析后），没填或格式不对就是 null。
  DateTime? get regularDateObj =>
      regularDate == null ? null : DateTime.tryParse(regularDate!);

  /// 有没有在用的试用期：填了时长又填了转正日期才算。
  bool get hasTrial => trialMonths > 0 && regularDateObj != null;

  /// 某一天是否还在试用期内（转正日期之前）。
  bool isTrialDay(DateTime date) {
    final rd = regularDateObj;
    if (!hasTrial || rd == null) return false;
    final d = DateTime(date.year, date.month, date.day);
    return d.isBefore(DateTime(rd.year, rd.month, rd.day));
  }

  /// 自定义扣费合计：比率按税前总收入算，固定数直接扣。
  double customDeduction(double gross) {
    double sum = 0;
    for (final it in deductions) {
      if (it.value <= 0) continue;
      sum += it.mode == 'ratio' ? gross * it.value : it.value;
    }
    return sum;
  }

  /// 正班时薪：用户填了就用填的，没填按底薪自动算（底薪 ÷ 21.75 ÷ 8）。
  double get effectiveRegularRate =>
      regularRate > 0 ? regularRate : baseSalary / 21.75 / 8;

  Map<String, dynamic> toJson() => {
    'baseSalary': baseSalary,
    'payDay': payDay,
    'regularHours': regularHours,
    'regularRate': regularRate,
    'otWeekday': otWeekday,
    'otWeekend': otWeekend,
    'otHoliday': otHoliday,
    'subsidy': subsidy,
    'deduction': deduction,
    'showShift': showShift,
    'showLocation': showLocation,
    'salaryMode': salaryMode,
    'trialMonths': trialMonths,
    'trialDailyHours': trialDailyHours,
    'trialBaseSalary': trialBaseSalary,
    'regularDate': regularDate,
    'salaryCurrency': salaryCurrency,
    'deductions': deductions.map((d) => d.toJson()).toList(),
  };

  factory SalarySettings.fromJson(Map<String, dynamic> json) {
    return SalarySettings(
      baseSalary: (json['baseSalary'] as num?)?.toDouble() ?? 3200,
      payDay: (json['payDay'] as num?)?.toInt() ?? 31,
      regularHours: (json['regularHours'] as num?)?.toDouble() ?? 8,
      regularRate: (json['regularRate'] as num?)?.toDouble() ?? 0,
      otWeekday: (json['otWeekday'] as num?)?.toDouble() ?? 23,
      otWeekend: (json['otWeekend'] as num?)?.toDouble() ?? 32,
      otHoliday: (json['otHoliday'] as num?)?.toDouble() ?? 48,
      subsidy: (json['subsidy'] as num?)?.toDouble() ?? 0,
      deduction: (json['deduction'] as num?)?.toDouble() ?? 0,
      showShift: json['showShift'] as bool? ?? true,
      showLocation: json['showLocation'] as bool? ?? true,
      salaryMode: json['salaryMode'] as String? ?? 'hourly',
      trialMonths: (json['trialMonths'] as num?)?.toInt() ?? 0,
      trialDailyHours: (json['trialDailyHours'] as num?)?.toDouble() ?? 0,
      trialBaseSalary: (json['trialBaseSalary'] as num?)?.toDouble() ?? 0,
      regularDate: json['regularDate'] as String?,
      salaryCurrency: json['salaryCurrency'] as String? ?? 'CNY',
      deductions: ((json['deductions'] as List?) ?? [])
          .whereType<Map>()
          .map((m) => DeductionItem.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
    );
  }

  SalarySettings copyWith({
    double? baseSalary,
    int? payDay,
    double? regularHours,
    double? regularRate,
    double? otWeekday,
    double? otWeekend,
    double? otHoliday,
    double? subsidy,
    double? deduction,
    bool? showShift,
    bool? showLocation,
    String? salaryMode,
    int? trialMonths,
    double? trialDailyHours,
    double? trialBaseSalary,
    String? regularDate,
    bool clearRegularDate = false,
    String? salaryCurrency,
    List<DeductionItem>? deductions,
  }) {
    return SalarySettings(
      baseSalary: baseSalary ?? this.baseSalary,
      payDay: payDay ?? this.payDay,
      regularHours: regularHours ?? this.regularHours,
      regularRate: regularRate ?? this.regularRate,
      otWeekday: otWeekday ?? this.otWeekday,
      otWeekend: otWeekend ?? this.otWeekend,
      otHoliday: otHoliday ?? this.otHoliday,
      subsidy: subsidy ?? this.subsidy,
      deduction: deduction ?? this.deduction,
      showShift: showShift ?? this.showShift,
      showLocation: showLocation ?? this.showLocation,
      salaryMode: salaryMode ?? this.salaryMode,
      trialMonths: trialMonths ?? this.trialMonths,
      trialDailyHours: trialDailyHours ?? this.trialDailyHours,
      trialBaseSalary: trialBaseSalary ?? this.trialBaseSalary,
      regularDate: clearRegularDate ? null : (regularDate ?? this.regularDate),
      salaryCurrency: salaryCurrency ?? this.salaryCurrency,
      deductions: deductions ?? this.deductions,
    );
  }
}

/// WebDAV 服务器设置（数据管理 → WebDAV）：存在 webdav_settings_v1。
/// 密码存在本机 SharedPreferences（只存在你的手机上），换手机需重填。
class WebDavSettings {
  final String url;
  final String username;
  final String password;
  final String userAgent;
  final String initialPath;
  final String remark;
  final bool trustAllCerts;
  final bool multiThread;

  const WebDavSettings({
    this.url = '',
    this.username = '',
    this.password = '',
    this.userAgent = '',
    this.initialPath = '',
    this.remark = '',
    this.trustAllCerts = false,
    this.multiThread = false,
  });

  bool get isSet => url.trim().isNotEmpty;

  Map<String, dynamic> toJson() => {
    'url': url,
    'username': username,
    'password': password,
    'userAgent': userAgent,
    'initialPath': initialPath,
    'remark': remark,
    'trustAllCerts': trustAllCerts,
    'multiThread': multiThread,
  };

  factory WebDavSettings.fromJson(Map<String, dynamic> json) {
    return WebDavSettings(
      url: json['url'] as String? ?? '',
      username: json['username'] as String? ?? '',
      password: json['password'] as String? ?? '',
      userAgent: json['userAgent'] as String? ?? '',
      initialPath: json['initialPath'] as String? ?? '',
      remark: json['remark'] as String? ?? '',
      trustAllCerts: json['trustAllCerts'] as bool? ?? false,
      multiThread: json['multiThread'] as bool? ?? false,
    );
  }

  WebDavSettings copyWith({
    String? url,
    String? username,
    String? password,
    String? userAgent,
    String? initialPath,
    String? remark,
    bool? trustAllCerts,
    bool? multiThread,
  }) {
    return WebDavSettings(
      url: url ?? this.url,
      username: username ?? this.username,
      password: password ?? this.password,
      userAgent: userAgent ?? this.userAgent,
      initialPath: initialPath ?? this.initialPath,
      remark: remark ?? this.remark,
      trustAllCerts: trustAllCerts ?? this.trustAllCerts,
      multiThread: multiThread ?? this.multiThread,
    );
  }
}

/// 最小 WebDAV 客户端（dart:io HttpClient，不另加依赖）：
/// 测试连接、上传备份（PUT）、列出备份（PROPFIND）、下载备份（GET）。
/// 信任所有证书 = 自签证书也接受；自定义 UA 为空时用默认 UA。
class WebDavClient {
  /// 服务器根地址：URL + 初始路径（去掉多余的 /）。
  static String baseUrl(WebDavSettings s) {
    var url = s.url.trim();
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    var path = s.initialPath.trim();
    while (path.startsWith('/')) {
      path = path.substring(1);
    }
    while (path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }
    return path.isEmpty ? url : '$url/$path';
  }

  static HttpClient _client(WebDavSettings s) {
    final c = HttpClient();
    if (s.trustAllCerts) {
      c.badCertificateCallback = (cert, host, port) => true;
    }
    return c;
  }

  /// HTTP 头只允许 ASCII：自定义 UA 里的中文/非 ASCII 字符要去掉，
  /// 否则 HttpClient 抛 FormatException（之前默认 UA“Pea时”就触发了它）。
  static String _asciiUA(String ua) {
    final clean = ua.replaceAll(RegExp(r'[^\x20-\x7E]'), '').trim();
    return clean.isEmpty ? 'PeaTime' : clean;
  }

  static void _auth(HttpClientRequest req, WebDavSettings s) {
    final ua = s.userAgent.trim();
    req.headers.set('User-Agent', _asciiUA(ua));
    if (s.username.isNotEmpty) {
      final cred = base64Encode(utf8.encode('${s.username}:${s.password}'));
      req.headers.set('Authorization', 'Basic $cred');
    }
  }

  /// 测试连接：对根地址发 PROPFIND，返回（成功？，提示）。
  static Future<(bool, String)> test(WebDavSettings s) async {
    if (s.url.trim().isEmpty) return (false, '请先填 URL');
    final client = _client(s);
    try {
      final req = await client
          .openUrl('PROPFIND', Uri.parse(baseUrl(s)))
          .timeout(const Duration(seconds: 15));
      req.headers.set('Depth', '0');
      _auth(req, s);
      final resp = await req.close().timeout(const Duration(seconds: 15));
      await resp.drain();
      if (resp.statusCode == 200 || resp.statusCode == 207) {
        return (true, '连接成功（${resp.statusCode}）');
      }
      if (resp.statusCode == 401 || resp.statusCode == 403) {
        return (false, '账号或密码不对（${resp.statusCode}）');
      }
      return (false, '服务器返回 ${resp.statusCode}');
    } on SocketException {
      return (false, '连不上服务器，请检查 URL 和网络');
    } on TimeoutException {
      return (false, '连接超时');
    } catch (e) {
      return (false, '连接失败：$e');
    } finally {
      client.close();
    }
  }

  /// 上传备份：PUT 到 根地址/文件名。返回（成功？，提示）。
  static Future<(bool, String)> upload(
    WebDavSettings s,
    String filename,
    List<int> bytes,
  ) async {
    if (s.url.trim().isEmpty) return (false, '请先填 URL');
    final client = _client(s);
    try {
      final req = await client
          .openUrl('PUT', Uri.parse('${baseUrl(s)}/$filename'))
          .timeout(const Duration(seconds: 30));
      req.headers.set('Content-Type', 'application/json');
      _auth(req, s);
      req.add(bytes);
      final resp = await req.close().timeout(const Duration(seconds: 60));
      await resp.drain();
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        return (true, '已上传到 WebDAV：$filename');
      }
      if (resp.statusCode == 401 || resp.statusCode == 403) {
        return (false, '账号或密码不对（${resp.statusCode}）');
      }
      return (false, '上传失败，服务器返回 ${resp.statusCode}');
    } on SocketException {
      return (false, '连不上服务器，请检查 URL 和网络');
    } on TimeoutException {
      return (false, '上传超时');
    } catch (e) {
      return (false, '上传失败：$e');
    } finally {
      client.close();
    }
  }

  /// 列出根目录下的备份文件（.json），返回（成功？，文件名，失败提示）。
  static Future<(bool, List<String>, String)> listBackups(
    WebDavSettings s,
  ) async {
    if (s.url.trim().isEmpty) return (false, <String>[], '请先填 URL');
    final client = _client(s);
    try {
      final req = await client
          .openUrl('PROPFIND', Uri.parse(baseUrl(s)))
          .timeout(const Duration(seconds: 15));
      req.headers.set('Depth', '1');
      _auth(req, s);
      final resp = await req.close().timeout(const Duration(seconds: 15));
      final body = await resp.transform(utf8.decoder).join();
      if (resp.statusCode != 200 && resp.statusCode != 207) {
        if (resp.statusCode == 401 || resp.statusCode == 403) {
          return (false, <String>[], '账号或密码不对（${resp.statusCode}）');
        }
        return (false, <String>[], '服务器返回 ${resp.statusCode}');
      }
      final names = <String>{};
      final hrefRe = RegExp(r'<(?:\w+:)?href>([^<]+)</(?:\w+:)?href>');
      for (final m in hrefRe.allMatches(body)) {
        var href = Uri.decodeComponent(m.group(1)!);
        if (href.endsWith('/')) continue;
        final name = href.split('/').last;
        if (name.endsWith('.json')) names.add(name);
      }
      return (true, names.toList()..sort(), '');
    } on SocketException {
      return (false, <String>[], '连不上服务器，请检查 URL 和网络');
    } on TimeoutException {
      return (false, <String>[], '连接超时');
    } catch (e) {
      return (false, <String>[], '读取失败：$e');
    } finally {
      client.close();
    }
  }

  /// 下载指定备份文件，返回（文件字节，失败提示）。
  static Future<(List<int>?, String)> download(
    WebDavSettings s,
    String filename,
  ) async {
    if (s.url.trim().isEmpty) return (null, '请先填 URL');
    final client = _client(s);
    try {
      final req = await client
          .openUrl('GET', Uri.parse('${baseUrl(s)}/$filename'))
          .timeout(const Duration(seconds: 15));
      _auth(req, s);
      final resp = await req.close().timeout(const Duration(seconds: 60));
      if (resp.statusCode != 200) {
        if (resp.statusCode == 401 || resp.statusCode == 403) {
          return (null, '账号或密码不对（${resp.statusCode}）');
        }
        return (null, '下载失败，服务器返回 ${resp.statusCode}');
      }
      final bytes = <int>[];
      await for (final chunk in resp) {
        bytes.addAll(chunk);
      }
      return (bytes, '');
    } on SocketException {
      return (null, '连不上服务器，请检查 URL 和网络');
    } on TimeoutException {
      return (null, '下载超时');
    } catch (e) {
      return (null, '下载失败：$e');
    } finally {
      client.close();
    }
  }
}

/// 月薪资汇总（图一蓝卡）：天数、小时、收入。
class SalarySummary {
  final int attendanceDays;
  final int restDays;
  final int leaveDays;
  final int overtimeDays;
  final double regularHours;
  final double otWeekdayHours;
  final double otWeekendHours;
  final double otHolidayHours;
  final double regularIncome;
  final double otIncome;
  final double pieceIncome;
  final double subsidy;
  final double deduction;
  final double totalIncome;
  final double customDeduction; // 自定义扣费合计（社保/个税/五险一金等）
  final double netIncome; // 实发 = 总收入 - 自定义扣费
  final int compLeaveDays; // 调休天数
  // 自定义扣费逐项（名字，金额），总览卡按名字逐项显示。
  final List<(String, double)> deductionBreakdown;

  const SalarySummary({
    required this.attendanceDays,
    required this.restDays,
    required this.leaveDays,
    required this.overtimeDays,
    required this.regularHours,
    required this.otWeekdayHours,
    required this.otWeekendHours,
    required this.otHolidayHours,
    required this.regularIncome,
    required this.otIncome,
    required this.pieceIncome,
    required this.subsidy,
    required this.deduction,
    required this.totalIncome,
    this.customDeduction = 0,
    this.netIncome = 0,
    this.compLeaveDays = 0,
    this.deductionBreakdown = const [],
  });
}

/// 目标可选货币：代码 →（符号，中文名）。金额只换显示符号，不做汇率换算，
/// 进度按数字直接比（本月总收入 ÷ 目标金额），请用同一种货币记薪资和目标。
const Map<String, ({String symbol, String name})> _goalCurrencies = {
  'CNY': (symbol: '¥', name: '人民币'),
  'USD': (symbol: '\$', name: '美元'),
  'CAD': (symbol: 'C\$', name: '加元'),
  'EUR': (symbol: '€', name: '欧元'),
  'GBP': (symbol: '£', name: '英镑'),
  'JPY': (symbol: '¥', name: '日元'),
  'HKD': (symbol: 'HK\$', name: '港币'),
  'AUD': (symbol: 'A\$', name: '澳元'),
  'SGD': (symbol: 'S\$', name: '新加坡元'),
};

/// 目标可选图标（设立目标页的图标网格，目标卡上显示所选图标）。
const List<IconData> _goalIcons = [
  Icons.flag,
  Icons.star,
  Icons.savings,
  Icons.home,
  Icons.directions_car,
  Icons.flight,
  Icons.school,
  Icons.favorite,
  Icons.health_and_safety,
  Icons.fitness_center,
  Icons.music_note,
  Icons.sports_esports,
  Icons.pets,
  Icons.shopping_bag,
  Icons.phone_iphone,
  Icons.laptop,
  Icons.watch,
  Icons.diamond,
  Icons.celebration,
  Icons.beach_access,
  Icons.directions_bike,
  Icons.restaurant,
  Icons.book,
  Icons.attach_money,
];

/// 目标卡颜色预设（设立目标页的颜色网格）；不选则跟随主题主色。
const List<Color> _goalColorPresets = [
  Color(0xFFE53935),
  Color(0xFFEF5350),
  Color(0xFFD32F2F),
  Color(0xFFEC407A),
  Color(0xFFE91E63),
  Color(0xFFF06292),
  Color(0xFFF48FB1),
  Color(0xFFFF7043),
  Color(0xFFFF9800),
  Color(0xFFFFB300),
  Color(0xFFFFEB3B),
  Color(0xFFFDD835),
  Color(0xFFCDDC39),
  Color(0xFF8BC34A),
  Color(0xFF43A047),
  Color(0xFF66BB6A),
  Color(0xFF00C853),
  Color(0xFF00ACC1),
  Color(0xFF26A69A),
  Color(0xFF00897B),
  Color(0xFF00796B),
  Color(0xFF42A5F5),
  Color(0xFF1E88E5),
  Color(0xFF1565C0),
  Color(0xFF3949AB),
  Color(0xFF5E35B1),
  Color(0xFF7E57C2),
  Color(0xFF8E24AA),
  Color(0xFFAB47BC),
  Color(0xFFD81B60),
  Color(0xFF8D6E63),
  Color(0xFF795548),
  Color(0xFF9E9E9E),
  Color(0xFF616161),
  Color(0xFF212121),
];

/// 首页“目标”：本月收入目标。进度 = 本月总收入 ÷ 目标金额；
/// 发薪日（方案里的入账日期）到了之后，本月进度定格为最终结果。
class GoalSettings {
  final String name;
  final double target;
  final String note;
  final String tag;
  final String currency;
  final int iconIndex;
  final int? colorValue;

  const GoalSettings({
    this.name = '',
    this.target = 0,
    this.note = '',
    this.tag = '',
    this.currency = 'CNY',
    this.iconIndex = 0,
    this.colorValue,
  });

  bool get isSet => target > 0;

  String get symbol => _goalCurrencies[currency]?.symbol ?? '¥';

  /// 目标卡用的颜色；null 表示跟随主题主色。
  Color? get goalColor => colorValue == null ? null : Color(colorValue!);

  IconData get icon => _goalIcons[iconIndex.clamp(0, _goalIcons.length - 1)];

  factory GoalSettings.fromJson(Map<String, dynamic> j) => GoalSettings(
    name: (j['name'] as String?) ?? '',
    target: (j['target'] as num?)?.toDouble() ?? 0,
    note: (j['note'] as String?) ?? '',
    tag: (j['tag'] as String?) ?? '',
    currency: (j['currency'] as String?) ?? 'CNY',
    iconIndex: (j['icon'] as int?) ?? 0,
    colorValue: j['color'] as int?,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'target': target,
    'note': note,
    'tag': tag,
    'currency': currency,
    'icon': iconIndex,
    'color': colorValue,
  };

  GoalSettings copyWith({
    String? name,
    double? target,
    String? note,
    String? tag,
    String? currency,
    int? iconIndex,
    int? colorValue,
  }) => GoalSettings(
    name: name ?? this.name,
    target: target ?? this.target,
    note: note ?? this.note,
    tag: tag ?? this.tag,
    currency: currency ?? this.currency,
    iconIndex: iconIndex ?? this.iconIndex,
    colorValue: colorValue ?? this.colorValue,
  );
}

/// 渐变大标题。
class _GradientText extends StatelessWidget {
  const _GradientText(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ShaderMask(
      shaderCallback: (bounds) => LinearGradient(
        colors: [scheme.primary, scheme.secondary],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, bounds.width, bounds.height)),
      child: Text(
        text,
        style: style.copyWith(color: Colors.white),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class WorkHoursApp extends StatefulWidget {
  const WorkHoursApp({super.key});

  @override
  State<WorkHoursApp> createState() => _WorkHoursAppState();
}

class _WorkHoursAppState extends State<WorkHoursApp> {
  ThemeMode _themeMode = ThemeMode.system;
  Color _lightBg = _defaultLightBg;
  Color _lightAccent = _defaultLightAccent;
  Color _darkBg = _defaultDarkBg;
  Color _darkAccent = _defaultDarkAccent;
  Color _holidayColor = _defaultHolidayColor;
  // 气泡颜色 / 气泡字体颜色 / App 字体主颜色：null = 跟随默认。
  Color? _bubbleColor;
  Color? _bubbleTextColor;
  Color? _fontColor;
  Color? _cellBorderColor; // 日历格子描边颜色，null=跟随主题默认
  double _fontScale = 1.0;

  @override
  void initState() {
    super.initState();
    _loadAppPrefs();
  }

  Future<void> _loadAppPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      final tm = prefs.getString(_prefsThemeMode);
      if (tm != null) {
        _themeMode = ThemeMode.values.firstWhere(
          (e) => e.name == tm,
          orElse: () => ThemeMode.system,
        );
      }
      _lightBg = Color(
        prefs.getInt(_prefsLightBg) ?? _defaultLightBg.toARGB32(),
      );
      _lightAccent = Color(
        prefs.getInt(_prefsLightAccent) ?? _defaultLightAccent.toARGB32(),
      );
      _darkBg = Color(prefs.getInt(_prefsDarkBg) ?? _defaultDarkBg.toARGB32());
      _darkAccent = Color(
        prefs.getInt(_prefsDarkAccent) ?? _defaultDarkAccent.toARGB32(),
      );
      _holidayColor = Color(
        prefs.getInt(_prefsHolidayColor) ?? _defaultHolidayColor.toARGB32(),
      );
      _bubbleColor = _colorFromInt(prefs.getInt(_prefsBubbleColor));
      _bubbleTextColor = _colorFromInt(prefs.getInt(_prefsBubbleTextColor));
      _fontColor = _colorFromInt(prefs.getInt(_prefsFontColor));
      _cellBorderColor = _colorFromInt(prefs.getInt(_prefsCellBorderColor));
      _fontScale = prefs.getDouble(_prefsFontScale) ?? 1.0;
    });
  }

  Future<void> _persistAppPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsThemeMode, _themeMode.name);
    await prefs.setInt(_prefsLightBg, _lightBg.toARGB32());
    await prefs.setInt(_prefsLightAccent, _lightAccent.toARGB32());
    await prefs.setInt(_prefsDarkBg, _darkBg.toARGB32());
    await prefs.setInt(_prefsDarkAccent, _darkAccent.toARGB32());
    await prefs.setInt(_prefsHolidayColor, _holidayColor.toARGB32());
    if (_bubbleColor == null) {
      await prefs.remove(_prefsBubbleColor);
    } else {
      await prefs.setInt(_prefsBubbleColor, _bubbleColor!.toARGB32());
    }
    if (_bubbleTextColor == null) {
      await prefs.remove(_prefsBubbleTextColor);
    } else {
      await prefs.setInt(_prefsBubbleTextColor, _bubbleTextColor!.toARGB32());
    }
    if (_fontColor == null) {
      await prefs.remove(_prefsFontColor);
    } else {
      await prefs.setInt(_prefsFontColor, _fontColor!.toARGB32());
    }
    if (_cellBorderColor == null) {
      await prefs.remove(_prefsCellBorderColor);
    } else {
      await prefs.setInt(_prefsCellBorderColor, _cellBorderColor!.toARGB32());
    }
    await prefs.setDouble(_prefsFontScale, _fontScale);
  }

  void _onColorChanged(String which, Color? c) {
    setState(() {
      switch (which) {
        case 'light_bg':
          if (c != null) _lightBg = c;
        case 'light_accent':
          if (c != null) _lightAccent = c;
        case 'dark_bg':
          if (c != null) _darkBg = c;
        case 'dark_accent':
          if (c != null) _darkAccent = c;
        case 'holiday':
          if (c != null) _holidayColor = c;
        case 'bubble':
          _bubbleColor = c;
        case 'bubble_text':
          _bubbleTextColor = c;
        case 'font':
          _fontColor = c;
        case 'cell_border':
          _cellBorderColor = c;
      }
    });
    _persistAppPrefs();
  }

  void _resetColors() {
    setState(() {
      _lightBg = _defaultLightBg;
      _lightAccent = _defaultLightAccent;
      _darkBg = _defaultDarkBg;
      _darkAccent = _defaultDarkAccent;
      _holidayColor = _defaultHolidayColor;
      _bubbleColor = null;
      _bubbleTextColor = null;
      _fontColor = null;
      _cellBorderColor = null;
    });
    _persistAppPrefs();
  }

  void _cycleTheme() {
    setState(() {
      _themeMode = switch (_themeMode) {
        ThemeMode.system => ThemeMode.light,
        ThemeMode.light => ThemeMode.dark,
        ThemeMode.dark => ThemeMode.system,
      };
    });
    _persistAppPrefs();
  }

  void _setFontScale(double v) {
    setState(() => _fontScale = v);
  }

  void _persistFontScale() {
    _persistAppPrefs();
  }

  /// 从备份导入应用级设置（主题、字号、颜色）。
  void _onImportAppSettings(
    ThemeMode? themeMode,
    double? fontScale,
    Color? lightBg,
    Color? lightAccent,
    Color? darkBg,
    Color? darkAccent,
    Color? holidayColor,
    Color? bubbleColor,
    Color? bubbleTextColor,
    Color? fontColor,
    Color? cellBorderColor,
  ) {
    setState(() {
      if (themeMode != null) _themeMode = themeMode;
      if (fontScale != null) _fontScale = fontScale;
      if (lightBg != null) _lightBg = lightBg;
      if (lightAccent != null) _lightAccent = lightAccent;
      if (darkBg != null) _darkBg = darkBg;
      if (darkAccent != null) _darkAccent = darkAccent;
      if (holidayColor != null) _holidayColor = holidayColor;
      if (bubbleColor != null) _bubbleColor = bubbleColor;
      if (bubbleTextColor != null) _bubbleTextColor = bubbleTextColor;
      if (fontColor != null) _fontColor = fontColor;
      if (cellBorderColor != null) _cellBorderColor = cellBorderColor;
    });
    _persistAppPrefs();
  }

  String get _themeLabel => switch (_themeMode) {
    ThemeMode.system => '跟随系统',
    ThemeMode.light => '浅色',
    ThemeMode.dark => '深色',
  };

  @override
  Widget build(BuildContext context) {
    final lightScheme = _schemeFor(
      dark: false,
      bg: _lightBg,
      accent: _lightAccent,
      fontColor: _fontColor,
    );
    final darkScheme = _schemeFor(
      dark: true,
      bg: _darkBg,
      accent: _darkAccent,
      fontColor: _fontColor,
    );
    return MaterialApp(
      title: 'Pea时',
      debugShowCheckedModeBanner: false,
      // 系统组件（日期选择器等）用简体中文。
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
      themeMode: _themeMode,
      theme: _md3Theme(lightScheme, _lightBg),
      darkTheme: _md3Theme(darkScheme, _darkBg),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(_fontScale)),
          child: child!,
        );
      },
      home: HomeShell(
        themeLabel: _themeLabel,
        themeMode: _themeMode,
        onCycleTheme: _cycleTheme,
        lightBg: _lightBg,
        lightAccent: _lightAccent,
        darkBg: _darkBg,
        darkAccent: _darkAccent,
        holidayColor: _holidayColor,
        bubbleColor: _bubbleColor,
        bubbleTextColor: _bubbleTextColor,
        fontColor: _fontColor,
        cellBorderColor: _cellBorderColor,
        onColorChanged: _onColorChanged,
        onResetColors: _resetColors,
        fontScale: _fontScale,
        onFontScaleChanged: _setFontScale,
        onFontScaleEnd: _persistFontScale,
        onImportAppSettings: _onImportAppSettings,
      ),
    );
  }
}

// ---------- 主壳：底部胶囊导航 + 五页 ----------
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.themeLabel,
    required this.themeMode,
    required this.onCycleTheme,
    required this.lightBg,
    required this.lightAccent,
    required this.darkBg,
    required this.darkAccent,
    required this.holidayColor,
    required this.bubbleColor,
    required this.bubbleTextColor,
    required this.fontColor,
    required this.cellBorderColor,
    required this.onColorChanged,
    required this.onResetColors,
    required this.fontScale,
    required this.onFontScaleChanged,
    required this.onFontScaleEnd,
    required this.onImportAppSettings,
  });

  final String themeLabel;
  final ThemeMode themeMode;
  final VoidCallback onCycleTheme;
  final Color lightBg;
  final Color lightAccent;
  final Color darkBg;
  final Color darkAccent;
  final Color holidayColor;
  final Color? bubbleColor;
  final Color? bubbleTextColor;
  final Color? fontColor;
  final Color? cellBorderColor;
  final void Function(String which, Color? color) onColorChanged;
  final VoidCallback onResetColors;
  final double fontScale;
  final void Function(double) onFontScaleChanged;
  final VoidCallback onFontScaleEnd;
  final void Function(
    ThemeMode?,
    double?,
    Color?,
    Color?,
    Color?,
    Color?,
    Color?,
    Color?,
    Color?,
    Color?,
    Color?,
  )
  onImportAppSettings;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  Map<String, WorkRecord> _records = {};
  // 打卡（出勤）与工时记录分开：打卡只记“今天来过”，不产生工时记录。
  Set<String> _checkedIn = {};
  SalarySettings _salary = const SalarySettings();
  WebDavSettings _webDav = const WebDavSettings();
  GoalSettings _goal = const GoalSettings();
  DateTime _viewMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  // 总览卡正在看的月份（默认本月，点卡片上的 ‹ › 可以看上个月）。
  DateTime _overviewMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    1,
  );
  DateTime? _selectedDay;
  int _tabIndex = 0;
  bool _loading = true;
  String _mySubPage = 'none';

  double _bubbleRoundness = 80;
  // 日历气泡大小 / 气泡字体大小（设置 → 界面颜色 → 日历）。
  double _bubbleSize = 15;
  double _bubbleFontSize = 10;
  double _bubbleShape = 1; // 气泡形状：0 长方形 ~ 1 圆形，默认 1
  double _cellBorderWidth = 1; // 日历格子描边粗细（0.5–3，默认 1）
  bool _showCellBorder = true; // 是否显示日历格子描边
  String _chartType = 'bar';
  bool _chartSwap = false;
  double _barHeight = 60;
  double _barIconSize = 22;
  // 日历每格第二颗 pill 显示什么：'income'=当日收入，'hours'=工时。
  String _calendarMode = 'income';
  // 日历视图：'grid'=日历格子，'list'=本月记录列表。
  String _calendarViewMode = 'grid';
  // 多选模式（仅内存，不持久化）：打开后点日期改为勾选/取消勾选。
  bool _multiSelect = false;
  final Set<String> _multiSelected = {};

  // 删除撤销横幅：自定义黑条 + 5 秒倒计时，超时自动消失。
  WorkRecord? _undoRecord;
  String? _undoKey;
  String _undoText = '';
  int _undoSeconds = 0;
  Timer? _undoTimer;

  String _username = 'user';
  Color _avatarColor = const Color(0xFF2563EB);
  int _avatarIconIndex = 0;
  String? _avatarPath;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _undoTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        _records = map.map(
          (k, v) => MapEntry(k, WorkRecord.fromJson(v as Map<String, dynamic>)),
        );
      } catch (_) {
        _records = {};
      }
    }
    // 打卡集合：老版本里 0 小时空备注的记录就是打卡，迁过来后删掉记录。
    final rawChecked = prefs.getString(_prefsCheckedIn);
    if (rawChecked != null && rawChecked.isNotEmpty) {
      try {
        _checkedIn = (jsonDecode(rawChecked) as List)
            .map((e) => e.toString())
            .toSet();
      } catch (_) {
        _checkedIn = {};
      }
    }
    final toMigrate = _records.entries
        .where(
          (e) =>
              e.value.hours == 0 &&
              e.value.note.isEmpty &&
              e.value.shift.isEmpty &&
              e.value.leaveHours == 0 &&
              e.value.location.isEmpty,
        )
        .map((e) => e.key)
        .toList();
    if (toMigrate.isNotEmpty) {
      for (final k in toMigrate) {
        _checkedIn.add(k);
        _records.remove(k);
      }
      _persist();
    }
    final rawSalary = prefs.getString(_prefsSalary);
    if (rawSalary != null && rawSalary.isNotEmpty) {
      try {
        _salary = SalarySettings.fromJson(
          jsonDecode(rawSalary) as Map<String, dynamic>,
        );
      } catch (_) {
        _salary = const SalarySettings();
      }
    }
    final rawGoal = prefs.getString(_prefsGoal);
    if (rawGoal != null && rawGoal.isNotEmpty) {
      try {
        _goal = GoalSettings.fromJson(
          jsonDecode(rawGoal) as Map<String, dynamic>,
        );
      } catch (_) {
        _goal = const GoalSettings();
      }
    }
    final rawWebDav = prefs.getString(_prefsWebDav);
    if (rawWebDav != null && rawWebDav.isNotEmpty) {
      try {
        _webDav = WebDavSettings.fromJson(
          jsonDecode(rawWebDav) as Map<String, dynamic>,
        );
      } catch (_) {
        _webDav = const WebDavSettings();
      }
    }
    _bubbleRoundness = prefs.getDouble(_prefsRoundness) ?? 80;
    _chartType = prefs.getString(_prefsChartType) ?? 'bar';
    _chartSwap = prefs.getBool(_prefsChartSwap) ?? false;
    _calendarMode = prefs.getString(_prefsCalendarMode) ?? 'income';
    _calendarViewMode = prefs.getString(_prefsCalendarView) ?? 'grid';
    _barHeight = prefs.getDouble(_prefsBarHeight) ?? 60;
    _barIconSize = prefs.getDouble(_prefsBarIcon) ?? 22;
    _bubbleSize = prefs.getDouble(_prefsBubbleSize) ?? 15;
    _bubbleFontSize = prefs.getDouble(_prefsBubbleFontSize) ?? 10;
    _bubbleShape = (prefs.getDouble(_prefsBubbleShape) ?? 1).clamp(0.0, 1.0);
    _cellBorderWidth = (prefs.getDouble(_prefsCellBorderWidth) ?? 1).clamp(
      0.5,
      3.0,
    );
    _showCellBorder = prefs.getBool(_prefsShowCellBorder) ?? true;
    _username = prefs.getString(_prefsUsername) ?? 'user';
    _avatarColor = Color(
      prefs.getInt(_prefsAvatarColor) ?? const Color(0xFF2563EB).toARGB32(),
    );
    _avatarIconIndex = prefs.getInt(_prefsAvatarIcon) ?? 0;
    final avatarFile = File(await _avatarFilePath());
    if (await avatarFile.exists()) _avatarPath = avatarFile.path;
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final map = _records.map((k, v) => MapEntry(k, v.toJson()));
    await prefs.setString(_prefsKey, jsonEncode(map));
    await prefs.setString(_prefsCheckedIn, jsonEncode(_checkedIn.toList()));
  }

  Future<void> _persistSalary() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsSalary, jsonEncode(_salary.toJson()));
  }

  Future<void> _persistGoal() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsGoal, jsonEncode(_goal.toJson()));
  }

  Future<void> _persistWebDav() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsWebDav, jsonEncode(_webDav.toJson()));
  }

  /// 打开 WebDAV 页（数据管理 → WebDAV）。
  void _openWebDav() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => WebDavPage(
          initial: _webDav,
          onSave: (s) {
            setState(() => _webDav = s);
            _persistWebDav();
          },
          onBuildBackupJson: _buildBackupJson,
          onRestoreJson: _applyBackupJson,
        ),
      ),
    );
  }

  Future<void> _persistDisplayPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_prefsRoundness, _bubbleRoundness);
    await prefs.setString(_prefsChartType, _chartType);
    await prefs.setBool(_prefsChartSwap, _chartSwap);
    await prefs.setString(_prefsCalendarMode, _calendarMode);
    await prefs.setString(_prefsCalendarView, _calendarViewMode);
    await prefs.setDouble(_prefsBarHeight, _barHeight);
    await prefs.setDouble(_prefsBarIcon, _barIconSize);
    await prefs.setDouble(_prefsBubbleSize, _bubbleSize);
    await prefs.setDouble(_prefsBubbleFontSize, _bubbleFontSize);
    await prefs.setDouble(_prefsBubbleShape, _bubbleShape);
    await prefs.setDouble(_prefsCellBorderWidth, _cellBorderWidth);
    await prefs.setBool(_prefsShowCellBorder, _showCellBorder);
  }

  Future<void> _persistProfile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsUsername, _username);
    await prefs.setInt(_prefsAvatarColor, _avatarColor.toARGB32());
    await prefs.setInt(_prefsAvatarIcon, _avatarIconIndex);
  }

  Future<void> _saveProfile(
    String username,
    Color color,
    int iconIndex, {
    String? avatarPath,
    bool removeAvatar = false,
  }) async {
    final avatarFile = File(await _avatarFilePath());
    if (removeAvatar) {
      if (await avatarFile.exists()) await avatarFile.delete();
      _avatarPath = null;
    } else if (avatarPath != null && avatarPath != _avatarPath) {
      await File(avatarPath).copy(avatarFile.path);
      try {
        await File(avatarPath).delete();
      } catch (_) {}
      // 清掉 FileImage 缓存，否则我的页仍显示旧头像。
      await FileImage(avatarFile).evict();
      _avatarPath = avatarFile.path;
    }
    setState(() {
      _username = username;
      _avatarColor = color;
      _avatarIconIndex = iconIndex;
    });
    await _persistProfile();
  }

  double _monthTotal(DateTime month) {
    double total = 0;
    for (final entry in _records.entries) {
      final parts = entry.key.split('-');
      if (parts.length == 3 &&
          int.parse(parts[0]) == month.year &&
          int.parse(parts[1]) == month.month) {
        total += entry.value.hours;
      }
    }
    return total;
  }

  double _weekTotal() {
    final now = DateTime.now();
    final monday = _dateOnly(now).subtract(Duration(days: now.weekday - 1));
    double total = 0;
    for (int i = 0; i < 7; i++) {
      final r = _records[_dateKey(monday.add(Duration(days: i)))];
      if (r != null) total += r.hours;
    }
    return total;
  }

  int _monthDays(DateTime month) {
    int count = 0;
    for (final key in _records.keys) {
      final parts = key.split('-');
      if (parts.length == 3 &&
          int.parse(parts[0]) == month.year &&
          int.parse(parts[1]) == month.month) {
        count++;
      }
    }
    return count;
  }

  int _streak() {
    bool attended(DateTime d) {
      final k = _dateKey(d);
      if (_checkedIn.contains(k)) return true;
      final r = _records[k];
      return r != null && r.hours > 0;
    }

    int count = 0;
    var d = _dateOnly(DateTime.now());
    if (!attended(d)) {
      d = d.subtract(const Duration(days: 1));
    }
    while (attended(d)) {
      count++;
      d = d.subtract(const Duration(days: 1));
    }
    return count;
  }

  /// 月薪资汇总：按方案算。出勤=打卡或记了工时且没请假；
  /// 请假=当天请假小时>0；加班=当天工时超过平时时长；
  /// 休息=当月周末里既没出勤也没请假的天。
  /// 平时正班只算工作日（周一~周五）里不超过平时时长的部分，
  /// 超出的算平时加班；周末的工时全算周末加班。
  /// 某一天用的薪资设置：还在试用期内（转正日期之前）就用试用期底薪与工时，
  /// 没填试用期工资/工时就跟正班的一样。
  SalarySettings _effectiveSalaryFor(DateTime date) {
    final s = _salary;
    if (!s.isTrialDay(date)) return s;
    return s.copyWith(
      baseSalary: s.trialBaseSalary > 0 ? s.trialBaseSalary : s.baseSalary,
      regularHours: s.trialDailyHours > 0 ? s.trialDailyHours : s.regularHours,
    );
  }

  SalarySummary _salarySummary(DateTime month) {
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    // 整月按月初那天算试用期（转正当月按转正后算）。
    final s = _effectiveSalaryFor(DateTime(month.year, month.month, 1));
    final rate = s.effectiveRegularRate;
    int attendance = 0, leave = 0, overtime = 0, rest = 0, compLeave = 0;
    double regH = 0, otWdH = 0, otWeH = 0, otHolH = 0, pieceInc = 0;
    double dayDed = 0, daySub = 0;
    for (int day = 1; day <= daysInMonth; day++) {
      final date = DateTime(month.year, month.month, day);
      final key = _dateKey(date);
      final r = _records[key];
      final hours = r?.hours ?? 0;
      final leaveH = r?.leaveHours ?? 0;
      final attended = (_checkedIn.contains(key) || hours > 0) && leaveH == 0;
      if (leaveH > 0) leave++;
      if (attended) attendance++;
      // 休息日 = 日历上标了“休息”的天；没标就是 0 天，周末不自动算休息。
      if (r?.shift == '休息') {
        rest++;
      }
      if (r?.compLeave == true) compLeave++;
      dayDed += r?.dayDeduction ?? 0;
      daySub += r?.daySubsidy ?? 0;
      final (dRegH, dOtWdH, dOtWeH, dOtHolH, dPiece) = _classifyDay(date, r, s);
      regH += dRegH;
      otWdH += dOtWdH;
      otWeH += dOtWeH;
      otHolH += dOtHolH;
      pieceInc += dPiece;
      if (dOtWdH > 0 || dOtWeH > 0 || dOtHolH > 0) overtime++;
    }
    // 固定月薪：正班直接发底薪；时薪：正班按小时算。
    final regularIncome = s.salaryMode == 'fixed' ? s.baseSalary : regH * rate;
    final otIncome =
        otWdH * s.otWeekday + otWeH * s.otWeekend + otHolH * s.otHoliday;
    final totalIncome =
        regularIncome +
        otIncome +
        pieceInc +
        s.subsidy +
        daySub -
        s.deduction -
        dayDed;
    // 自定义扣费按税前总收入算（比率）或直接扣（固定数），实发再扣掉它。
    final gross = regularIncome + otIncome + pieceInc + s.subsidy;
    final customDed = _salary.customDeduction(gross);
    // 逐项明细：每项扣了多少，总览卡按名字逐项显示。
    final breakdown = <(String, double)>[];
    for (final it in _salary.deductions) {
      if (it.value <= 0) continue;
      final amt = it.mode == 'ratio' ? gross * it.value : it.value;
      breakdown.add((it.name.isEmpty ? '未命名' : it.name, amt));
    }
    return SalarySummary(
      attendanceDays: attendance,
      restDays: rest,
      leaveDays: leave,
      overtimeDays: overtime,
      regularHours: regH,
      otWeekdayHours: otWdH,
      otWeekendHours: otWeH,
      otHolidayHours: otHolH,
      regularIncome: regularIncome,
      otIncome: otIncome,
      pieceIncome: pieceInc,
      // 当天补贴/扣费（记工时页填的）算进本月补贴/扣款里。
      subsidy: s.subsidy + daySub,
      deduction: s.deduction + dayDed,
      totalIncome: totalIncome,
      customDeduction: customDed,
      netIncome: totalIncome - customDed,
      compLeaveDays: compLeave,
      deductionBreakdown: breakdown,
    );
  }

  /// 某一天的收入（日历上红色收入 pill）：正班 + 加班 + 计件。
  /// 固定月薪模式下正班不按天算，只算加班与计件。
  double _dayIncome(DateTime date) {
    final r = _records[_dateKey(date)];
    if (r == null) return 0;
    final s = _effectiveSalaryFor(date);
    final (regH, otWdH, otWeH, otHolH, piece) = _classifyDay(date, r, s);
    final reg = s.salaryMode == 'fixed' ? 0.0 : regH * s.effectiveRegularRate;
    return reg +
        otWdH * s.otWeekday +
        otWeH * s.otWeekend +
        otHolH * s.otHoliday +
        piece +
        r.daySubsidy -
        r.dayDeduction;
  }

  /// 某个月每一天的收入（日历用），key 是 yyyy-MM-dd。
  Map<String, double> _monthDayIncomes(DateTime month) {
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final map = <String, double>{};
    for (int day = 1; day <= daysInMonth; day++) {
      final date = DateTime(month.year, month.month, day);
      final income = _dayIncome(date);
      if (income > 0) map[_dateKey(date)] = income;
    }
    return map;
  }

  /// 设请假：主页或日历都能调。hours 为 0 时清除当天请假。
  void _setLeave(DateTime day, double hours) {
    final key = _dateKey(day);
    final existing = _records[key];
    setState(() {
      if (existing == null) {
        if (hours > 0) _records[key] = WorkRecord(hours: 0, leaveHours: hours);
      } else {
        _records[key] = existing.copyWith(leaveHours: hours);
      }
    });
    _persist();
  }

  double get _totalHours => _records.values.fold(0.0, (a, r) => a + r.hours);

  List<MapEntry<DateTime, WorkRecord>> _monthRecords(DateTime month) {
    final list = <MapEntry<DateTime, WorkRecord>>[];
    for (final entry in _records.entries) {
      final parts = entry.key.split('-');
      if (parts.length == 3 &&
          int.parse(parts[0]) == month.year &&
          int.parse(parts[1]) == month.month) {
        list.add(
          MapEntry(
            DateTime(
              int.parse(parts[0]),
              int.parse(parts[1]),
              int.parse(parts[2]),
            ),
            entry.value,
          ),
        );
      }
    }
    list.sort((a, b) => b.key.compareTo(a.key));
    return list;
  }

  List<MapEntry<DateTime, WorkRecord>> get _allRecords {
    final list = <MapEntry<DateTime, WorkRecord>>[];
    for (final entry in _records.entries) {
      final parts = entry.key.split('-');
      if (parts.length == 3) {
        list.add(
          MapEntry(
            DateTime(
              int.parse(parts[0]),
              int.parse(parts[1]),
              int.parse(parts[2]),
            ),
            entry.value,
          ),
        );
      }
    }
    list.sort((a, b) => b.key.compareTo(a.key));
    return list;
  }

  void _setTab(int index) {
    setState(() {
      _tabIndex = index;
      if (index != 4) _mySubPage = 'none';
    });
  }

  /// 一键打卡：就是普通的打卡，不填工时、不产生工时记录，
  /// 只记今天来过；工时另外在日历里记。
  void _quickCheckIn() {
    final now = DateTime.now();
    final key = _dateKey(now);
    if (_checkedIn.contains(key)) return;
    setState(() => _checkedIn.add(key));
    _persist();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('打卡成功 · ${now.month}月${now.day}日')));
  }

  /// 点日历上的日期打开记工时二级页面（不再弹底部弹窗）。
  void _openEditor(DateTime day) {
    final key = _dateKey(day);
    final existing = _records[key];
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => RecordEditorPage(
          date: day,
          initial: existing,
          showShift: _salary.showShift,
          showLocation: _salary.showLocation,
          onShowShiftChanged: (v) {
            setState(() => _salary = _salary.copyWith(showShift: v));
            _persistSalary();
          },
          onShowLocationChanged: (v) {
            setState(() => _salary = _salary.copyWith(showLocation: v));
            _persistSalary();
          },
          onSave: (record) {
            setState(() {
              _records[key] = record;
            });
            _persist();
          },
          onDelete: existing == null
              ? null
              : () {
                  final removed = _records[key]!;
                  setState(() => _records.remove(key));
                  _persist();
                  _showUndoBanner(removed, key);
                },
        ),
      ),
    );
  }

  /// 打开方案页（图二）：改底薪、费率。
  void _openSalaryScheme() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => SalarySchemePage(
          initial: _salary,
          onChanged: (s) {
            setState(() => _salary = s);
            _persistSalary();
          },
        ),
      ),
    );
  }

  /// 打开设立目标子页面（Streak“新建习惯”页结构改）。
  void _openGoalSetup() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => GoalSetupPage(
          initial: _goal,
          onSave: (g) {
            setState(() => _goal = g);
            _persistGoal();
          },
          onDelete: _goal.isSet
              ? () {
                  setState(() => _goal = const GoalSettings());
                  _persistGoal();
                }
              : null,
        ),
      ),
    );
  }

  /// 请假弹窗：主页和日历都能调，选日期 + 请假小时。
  void _showLeaveDialog([DateTime? presetDay]) {
    final now = DateTime.now();
    DateTime day = presetDay ?? _dateOnly(now);
    final key0 = _dateKey(day);
    final hoursController = TextEditingController(
      text: _records[key0] == null || _records[key0]!.leaveHours == 0
          ? ''
          : _fmtHours(_records[key0]!.leaveHours),
    );
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('请假'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: day,
                        firstDate: DateTime(now.year - 1, 1, 1),
                        lastDate: DateTime(now.year + 1, 12, 31),
                      );
                      if (picked != null) {
                        setDialogState(() {
                          day = _dateOnly(picked);
                          final k = _dateKey(day);
                          final r = _records[k];
                          hoursController.text = r == null || r.leaveHours == 0
                              ? ''
                              : _fmtHours(r.leaveHours);
                        });
                      }
                    },
                    icon: const Icon(Icons.calendar_month_outlined),
                    label: Text(
                      '${day.year}年${day.month}月${day.day}日 星期${_weekdayNames[day.weekday - 1]}',
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: hoursController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: '请假时长',
                      hintText: '例如 8 或 4',
                      border: OutlineInputBorder(),
                      suffixText: '小时',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '填 0 或留空表示取消当天请假。',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('取消'),
                ),
                FilledButton(
                  onPressed: () {
                    final h = double.tryParse(hoursController.text.trim()) ?? 0;
                    if (h < 0 || h > 24) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        const SnackBar(content: Text('请输入 0–24 之间的小时数')),
                      );
                      return;
                    }
                    _setLeave(day, h);
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          h > 0
                              ? '已请假 ${_fmtHours(h)} 小时 · ${day.month}月${day.day}日'
                              : '已取消 ${day.month}月${day.day}日请假',
                        ),
                      ),
                    );
                  },
                  child: const Text('保存'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _editProfile() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => ProfileEditorSheet(
        username: _username,
        avatarColor: _avatarColor,
        avatarIconIndex: _avatarIconIndex,
        avatarPath: _avatarPath,
        onSave:
            (
              name,
              color,
              iconIndex, {
              String? avatarPath,
              bool removeAvatar = false,
            }) {
              _saveProfile(
                name,
                color,
                iconIndex,
                avatarPath: avatarPath,
                removeAvatar: removeAvatar,
              );
            },
      ),
    );
  }

  /// 删除后弹出自定义撤销横幅：黑条上显示 5 秒倒计时，超时自动消失，
  /// 之后删除不可撤销。再次删除会取消旧横幅、重新计时。
  void _showUndoBanner(WorkRecord removed, String key) {
    _undoTimer?.cancel();
    setState(() {
      _undoRecord = removed;
      _undoKey = key;
      _undoText = '已删除 ${_fmtHours(removed.hours)} 小时';
      _undoSeconds = 5;
    });
    _undoTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_undoSeconds <= 1) {
        t.cancel();
        setState(() {
          _undoRecord = null;
          _undoKey = null;
          _undoSeconds = 0;
        });
      } else {
        setState(() => _undoSeconds--);
      }
    });
  }

  void _undoDelete() {
    final record = _undoRecord;
    final key = _undoKey;
    _undoTimer?.cancel();
    if (record != null && key != null) {
      setState(() {
        _records[key] = record;
        _undoRecord = null;
        _undoKey = null;
        _undoSeconds = 0;
      });
      _persist();
    }
  }

  /// 撤销横幅：黑色圆角条，悬在底栏上方；中间是倒计时，超时自动消失。
  Widget _buildUndoBanner() {
    return Positioned(
      left: 16,
      right: 16,
      bottom: _barHeight + 36 + MediaQuery.of(context).padding.bottom,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1F1F1F),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Text(
                _undoText,
                style: const TextStyle(color: Colors.white, fontSize: 15),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$_undoSeconds秒',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 12),
            InkWell(
              onTap: _undoDelete,
              child: const Text(
                '撤销',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _deleteRecord(String key) {
    final removed = _records[key];
    if (removed == null) return;
    setState(() => _records.remove(key));
    _persist();
    _showUndoBanner(removed, key);
  }

  /// 多选：清除当前勾选（不退出多选模式）。
  void _clearMultiSelected() {
    setState(() => _multiSelected.clear());
  }

  /// 多选：批量删除已勾选日期的记录（先确认，删完退出多选）。
  Future<void> _deleteMultiSelected() async {
    final count = _multiSelected.length;
    if (count == 0) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除所选记录？'),
        content: Text('将删除已选 $count 天的工时记录，这个操作不能撤销。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() {
      for (final k in _multiSelected) {
        _records.remove(k);
      }
      _multiSelected.clear();
      _multiSelect = false;
    });
    await _persist();
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('已删除 $count 天的记录')));
  }

  void _showDataSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                '数据管理',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.file_upload_outlined),
                title: const Text('导出备份'),
                subtitle: const Text('把全部数据存成一个备份文件'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _exportBackup();
                },
              ),
              ListTile(
                leading: const Icon(Icons.file_download_outlined),
                title: const Text('导入备份'),
                subtitle: const Text('从备份文件恢复全部数据'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _importBackup();
                },
              ),
              ListTile(
                leading: const Icon(Icons.cloud_outlined),
                title: const Text('WebDAV'),
                subtitle: const Text('备份到 WebDAV 服务器或从服务器恢复'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _openWebDav();
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: const Text('清空全部记录'),
                subtitle: const Text('删除所有日期的工时'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _clearAll();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 备份文件名（本地导出和 WebDAV 共用）。
  String _backupFileName([DateTime? now]) {
    final t = now ?? DateTime.now();
    return 'work_hours_backup_${t.year}${t.month.toString().padLeft(2, '0')}${t.day.toString().padLeft(2, '0')}_${t.hour.toString().padLeft(2, '0')}${t.minute.toString().padLeft(2, '0')}.json';
  }

  /// 生成全部数据的备份 JSON（本地导出和 WebDAV 上传共用）。
  Future<String> _buildBackupJson() async {
    final dir = await getApplicationDocumentsDirectory();
    final avatarFile = File('${dir.path}/avatar.jpg');
    String? avatarB64;
    if (await avatarFile.exists()) {
      avatarB64 = base64Encode(await avatarFile.readAsBytes());
    }
    final backup = {
      'app': 'work_hours',
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'records': _records.map((k, v) => MapEntry(k, v.toJson())),
      'checked_in': _checkedIn.toList(),
      'salary': _salary.toJson(),
      'goal': _goal.toJson(),
      'settings': {
        'theme_mode': widget.themeMode.name,
        'font_scale': widget.fontScale,
        'bubble_roundness': _bubbleRoundness,
        'chart_type': _chartType,
        'chart_swap_axes': _chartSwap,
        'bottom_bar_height': _barHeight,
        'bottom_bar_icon_size': _barIconSize,
        'light_bg': widget.lightBg.toARGB32(),
        'light_accent': widget.lightAccent.toARGB32(),
        'dark_bg': widget.darkBg.toARGB32(),
        'dark_accent': widget.darkAccent.toARGB32(),
        'holiday_color': widget.holidayColor.toARGB32(),
        'bubble_color': widget.bubbleColor?.toARGB32(),
        'bubble_text_color': widget.bubbleTextColor?.toARGB32(),
        'font_color': widget.fontColor?.toARGB32(),
        'cell_border_color': widget.cellBorderColor?.toARGB32(),
        'bubble_size': _bubbleSize,
        'bubble_font_size': _bubbleFontSize,
        'bubble_shape': _bubbleShape,
        'cell_border_width': _cellBorderWidth,
        'show_cell_border': _showCellBorder,
      },
      'profile': {
        'username': _username,
        'avatar_color': _avatarColor.toARGB32(),
        'avatar_icon': _avatarIconIndex,
        'avatar_image': avatarB64,
      },
    };
    return jsonEncode(backup);
  }

  /// 导出全部数据：工时、打卡、设置、颜色、用户名、头像。
  Future<void> _exportBackup() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final json = await _buildBackupJson();
      final file = File('${dir.path}/${_backupFileName()}');
      await file.writeAsString(json);
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], text: 'Pea时备份'),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('导出失败，请重试')));
    }
  }

  /// 把备份 JSON 恢复到全部数据（本地导入和 WebDAV 恢复共用）。
  /// 成功返回 true；不是 Pea时备份或已损坏返回 false。
  Future<bool> _applyBackupJson(String text) async {
    try {
      final data = jsonDecode(text) as Map<String, dynamic>;
      if (data['app'] != 'work_hours') return false;

      final recs = data['records'] as Map<String, dynamic>?;
      if (recs != null) {
        final map = <String, WorkRecord>{};
        recs.forEach((k, v) {
          try {
            map[k] = WorkRecord.fromJson(v as Map<String, dynamic>);
          } catch (_) {}
        });
        _records = map;
      }

      final ci = data['checked_in'] as List?;
      if (ci != null) {
        _checkedIn = ci.map((e) => e.toString()).toSet();
      }
      final sal = data['salary'] as Map<String, dynamic>?;
      if (sal != null) {
        try {
          _salary = SalarySettings.fromJson(sal);
        } catch (_) {}
      }
      final goalJson = data['goal'] as Map<String, dynamic>?;
      if (goalJson != null) {
        try {
          _goal = GoalSettings.fromJson(goalJson);
        } catch (_) {}
      }

      ThemeMode? newTheme;
      double? newFontScale;
      Color? lb, la, db, da, hc, bc, btc, fc, cbc;
      final s = data['settings'] as Map<String, dynamic>?;
      if (s != null) {
        _bubbleRoundness =
            (s['bubble_roundness'] as num?)?.toDouble() ?? _bubbleRoundness;
        _chartType = s['chart_type'] as String? ?? _chartType;
        _chartSwap = s['chart_swap_axes'] as bool? ?? _chartSwap;
        _barHeight = (s['bottom_bar_height'] as num?)?.toDouble() ?? _barHeight;
        _barIconSize =
            (s['bottom_bar_icon_size'] as num?)?.toDouble() ?? _barIconSize;
        final tm = s['theme_mode'] as String?;
        if (tm != null) {
          newTheme = ThemeMode.values.firstWhere(
            (e) => e.name == tm,
            orElse: () => ThemeMode.system,
          );
        }
        newFontScale = (s['font_scale'] as num?)?.toDouble();
        lb = _colorFromInt(s['light_bg']);
        la = _colorFromInt(s['light_accent']);
        db = _colorFromInt(s['dark_bg']);
        da = _colorFromInt(s['dark_accent']);
        hc = _colorFromInt(s['holiday_color']);
        bc = _colorFromInt(s['bubble_color']);
        btc = _colorFromInt(s['bubble_text_color']);
        fc = _colorFromInt(s['font_color']);
        cbc = _colorFromInt(s['cell_border_color']);
        _bubbleSize = (s['bubble_size'] as num?)?.toDouble() ?? _bubbleSize;
        _bubbleFontSize =
            (s['bubble_font_size'] as num?)?.toDouble() ?? _bubbleFontSize;
        _bubbleShape = ((s['bubble_shape'] as num?)?.toDouble() ?? _bubbleShape)
            .clamp(0.0, 1.0);
        _cellBorderWidth =
            ((s['cell_border_width'] as num?)?.toDouble() ?? _cellBorderWidth)
                .clamp(0.5, 3.0);
        _showCellBorder = s['show_cell_border'] as bool? ?? _showCellBorder;
      }

      final p = data['profile'] as Map<String, dynamic>?;
      if (p != null) {
        _username = p['username'] as String? ?? _username;
        final ac = _colorFromInt(p['avatar_color']);
        if (ac != null) _avatarColor = ac;
        _avatarIconIndex = p['avatar_icon'] as int? ?? _avatarIconIndex;
        final dir = await getApplicationDocumentsDirectory();
        final avatarFile = File('${dir.path}/avatar.jpg');
        if (p.containsKey('avatar_image')) {
          final b64 = p['avatar_image'] as String?;
          if (b64 != null && b64.isNotEmpty) {
            await avatarFile.writeAsBytes(base64Decode(b64));
            await FileImage(avatarFile).evict();
            _avatarPath = avatarFile.path;
          } else {
            if (await avatarFile.exists()) await avatarFile.delete();
            await FileImage(avatarFile).evict();
            _avatarPath = null;
          }
        }
      }

      setState(() {});
      await _persist();
      await _persistSalary();
      await _persistGoal();
      await _persistDisplayPrefs();
      await _persistProfile();
      widget.onImportAppSettings(
        newTheme,
        newFontScale,
        lb,
        la,
        db,
        da,
        hc,
        bc,
        btc,
        fc,
        cbc,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// 从备份文件恢复全部数据。
  Future<void> _importBackup() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (files.isEmpty) return;
      final path = files.first.path;
      if (path == null) return;
      final ok = await _applyBackupJson(await File(path).readAsString());
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(ok ? '导入成功' : '导入失败：文件无效或已损坏')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('导入失败：文件无效或已损坏')));
    }
  }

  Future<void> _clearAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('清空全部记录？'),
        content: const Text('所有日期的工时记录和打卡都会删除，这个操作不能撤销。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('清空'),
          ),
        ],
      ),
    );
    if (ok == true) {
      setState(() {
        _records.clear();
        _checkedIn.clear();
      });
      await _persist();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('已清空全部记录')));
    }
  }

  void _prevMonth() => setState(() {
    _viewMonth = DateTime(_viewMonth.year, _viewMonth.month - 1, 1);
  });

  void _nextMonth() => setState(() {
    _viewMonth = DateTime(_viewMonth.year, _viewMonth.month + 1, 1);
  });

  void _goThisMonth() => setState(() {
    _viewMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  });

  void _jumpToMonth(DateTime d) {
    setState(() => _viewMonth = DateTime(d.year, d.month, 1));
  }

  Widget _myTabChild(double bottomPadding) {
    switch (_mySubPage) {
      case 'settings':
        return SettingsPage(
          themeLabel: widget.themeLabel,
          onCycleTheme: widget.onCycleTheme,
          bubbleRoundness: _bubbleRoundness,
          onRoundnessChanged: (v) {
            setState(() => _bubbleRoundness = v);
          },
          onRoundnessEnd: (v) {
            _bubbleRoundness = v;
            _persistDisplayPrefs();
          },
          chartType: _chartType,
          onChartTypeChanged: (t) {
            setState(() => _chartType = t);
            _persistDisplayPrefs();
          },
          chartSwap: _chartSwap,
          onChartSwapChanged: (v) {
            setState(() => _chartSwap = v);
            _persistDisplayPrefs();
          },
          lightBg: widget.lightBg,
          lightAccent: widget.lightAccent,
          darkBg: widget.darkBg,
          darkAccent: widget.darkAccent,
          holidayColor: widget.holidayColor,
          bubbleColor: widget.bubbleColor,
          bubbleTextColor: widget.bubbleTextColor,
          fontColor: widget.fontColor,
          bubbleSize: _bubbleSize,
          bubbleFontSize: _bubbleFontSize,
          bubbleShape: _bubbleShape,
          cellBorderColor: widget.cellBorderColor,
          cellBorderWidth: _cellBorderWidth,
          showCellBorder: _showCellBorder,
          onCellBorderWidthChanged: (v) {
            setState(() => _cellBorderWidth = v);
          },
          onCellBorderWidthEnd: _persistDisplayPrefs,
          onShowCellBorderChanged: (v) {
            setState(() => _showCellBorder = v);
            _persistDisplayPrefs();
          },
          onBubbleSizeChanged: (v) {
            setState(() => _bubbleSize = v);
          },
          onBubbleSizeEnd: _persistDisplayPrefs,
          onBubbleFontSizeChanged: (v) {
            setState(() => _bubbleFontSize = v);
          },
          onBubbleFontSizeEnd: _persistDisplayPrefs,
          onBubbleShapeChanged: (v) {
            setState(() => _bubbleShape = v);
          },
          onBubbleShapeEnd: _persistDisplayPrefs,
          onColorChanged: widget.onColorChanged,
          onResetColors: widget.onResetColors,
          fontScale: widget.fontScale,
          onFontScaleChanged: widget.onFontScaleChanged,
          onFontScaleEnd: widget.onFontScaleEnd,
          barHeight: _barHeight,
          onBarHeightChanged: (v) {
            setState(() => _barHeight = v);
          },
          onBarHeightEnd: _persistDisplayPrefs,
          barIconSize: _barIconSize,
          onBarIconSizeChanged: (v) {
            setState(() => _barIconSize = v);
          },
          onBarIconSizeEnd: _persistDisplayPrefs,
          onShowDataSheet: _showDataSheet,
          onBack: () => setState(() => _mySubPage = 'none'),
          bottomPadding: bottomPadding,
        );
      case 'about':
        return AboutPage(
          onBack: () => setState(() => _mySubPage = 'none'),
          onShowDataSheet: _showDataSheet,
          bottomPadding: bottomPadding,
        );
      default:
        return MyPage(
          username: _username,
          avatarColor: _avatarColor,
          avatarIconIndex: _avatarIconIndex,
          avatarPath: _avatarPath,
          totalDays: _records.length,
          totalHours: _totalHours,
          onEditProfile: _editProfile,
          onOpenSettings: () => setState(() => _mySubPage = 'settings'),
          onOpenAbout: () => setState(() => _mySubPage = 'about'),
          onShowDataSheet: _showDataSheet,
          bottomPadding: bottomPadding,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final now = DateTime.now();
    final todayKey = _dateKey(now);
    // 页面底部留白：底栏高度 + 边距 + 系统导航条，让内容能滚到底栏上方，
    // 也让毛玻璃底栏有内容可模糊；留白给足，底部卡片不会贴着底栏。
    final pageBottomPadding =
        _barHeight + 80 + MediaQuery.of(context).padding.bottom;

    return Scaffold(
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Stack(
                children: [
                  IndexedStack(
                    index: _tabIndex,
                    children: [
                      _PageTransition(
                        active: _tabIndex == 0,
                        child: HomePage(
                          todayRecord: _records[todayKey],
                          checkedIn: _checkedIn.contains(todayKey),
                          monthTotal: _monthTotal(_viewMonth),
                          monthDays: _monthDays(_viewMonth),
                          weekTotal: _weekTotal(),
                          streak: _streak(),
                          salary: _salarySummary(_overviewMonth),
                          salaryCurrency: _salary.salaryCurrency,
                          salaryMonth: _overviewMonth,
                          onPrevSalaryMonth: () {
                            setState(() {
                              _overviewMonth = DateTime(
                                _overviewMonth.year,
                                _overviewMonth.month - 1,
                                1,
                              );
                            });
                          },
                          onNextSalaryMonth: () {
                            final nowM = DateTime(now.year, now.month, 1);
                            if (_overviewMonth.isBefore(nowM)) {
                              setState(() {
                                _overviewMonth = DateTime(
                                  _overviewMonth.year,
                                  _overviewMonth.month + 1,
                                  1,
                                );
                              });
                            }
                          },
                          goal: _goal,
                          payDay: _salary.payDay,
                          onEditGoal: _openGoalSetup,
                          onCheckIn: _quickCheckIn,
                          onEditToday: () => _openEditor(_dateOnly(now)),
                          onGoCalendar: () => _setTab(1),
                          onOpenSalary: _openSalaryScheme,
                          onRequestLeave: () => _showLeaveDialog(),
                          bottomPadding: pageBottomPadding,
                        ),
                      ),
                      _PageTransition(
                        active: _tabIndex == 1,
                        child: CalendarPage(
                          records: _records,
                          checkedIn: _checkedIn,
                          viewMonth: _viewMonth,
                          selectedDay: _selectedDay,
                          streak: _streak(),
                          monthTotal: _monthTotal(_viewMonth),
                          weekTotal: _weekTotal(),
                          monthDays: _monthDays(_viewMonth),
                          onPrevMonth: _prevMonth,
                          onNextMonth: _nextMonth,
                          monthRecords: _monthRecords(_viewMonth),
                          bubbleRoundness: _bubbleRoundness,
                          dayIncome: _monthDayIncomes(_viewMonth),
                          displayMode: _calendarMode,
                          onDisplayModeChanged: (m) {
                            setState(() => _calendarMode = m);
                            _persistDisplayPrefs();
                          },
                          viewMode: _calendarViewMode,
                          onViewModeChanged: (m) {
                            setState(() => _calendarViewMode = m);
                            _persistDisplayPrefs();
                          },
                          multiSelect: _multiSelect,
                          onMultiSelectChanged: (v) {
                            setState(() {
                              _multiSelect = v;
                              _multiSelected.clear();
                            });
                          },
                          multiSelected: _multiSelected,
                          onClearMultiSelected: _clearMultiSelected,
                          onDeleteMultiSelected: _deleteMultiSelected,
                          onViewAllRecords: () => _setTab(2),
                          holidayColor: widget.holidayColor,
                          bubbleColor: widget.bubbleColor,
                          bubbleTextColor: widget.bubbleTextColor,
                          bubbleSize: _bubbleSize,
                          bubbleFontSize: _bubbleFontSize,
                          bubbleShape: _bubbleShape,
                          cellBorderColor: widget.cellBorderColor,
                          cellBorderWidth: _cellBorderWidth,
                          showCellBorder: _showCellBorder,
                          onJumpToMonth: _jumpToMonth,
                          onSelectDay: (d) {
                            setState(() => _selectedDay = d);
                            // 多选模式下点日期只勾选，不开编辑页。
                            if (_multiSelect) {
                              final k = _dateKey(d);
                              if (_multiSelected.contains(k)) {
                                _multiSelected.remove(k);
                              } else {
                                _multiSelected.add(k);
                              }
                              return;
                            }
                            _openEditor(d);
                          },
                          onEditRecord: (d) {
                            setState(() => _selectedDay = d);
                            _openEditor(d);
                          },
                          bottomPadding: pageBottomPadding,
                        ),
                      ),
                      _PageTransition(
                        active: _tabIndex == 2,
                        child: RecordsPage(
                          records: _allRecords,
                          onEdit: (d) {
                            setState(() => _selectedDay = d);
                            _openEditor(d);
                          },
                          onDelete: (d) => _deleteRecord(_dateKey(d)),
                          bottomPadding: pageBottomPadding,
                        ),
                      ),
                      _PageTransition(
                        active: _tabIndex == 3,
                        child: StatsPage(
                          records: _records,
                          viewMonth: _viewMonth,
                          chartType: _chartType,
                          chartSwap: _chartSwap,
                          onPrevMonth: _prevMonth,
                          onNextMonth: _nextMonth,
                          onGoThisMonth: _goThisMonth,
                          bottomPadding: pageBottomPadding,
                        ),
                      ),
                      _PageTransition(
                        active: _tabIndex == 4,
                        child: _myTabChild(pageBottomPadding),
                      ),
                    ],
                  ),
                  if (_undoRecord != null) _buildUndoBanner(),
                ],
              ),
      ),
      bottomNavigationBar: _LiquidGlassBar(
        tabIndex: _tabIndex,
        barHeight: _barHeight,
        barIconSize: _barIconSize,
        scheme: scheme,
        isDark: isDark,
        onTabChanged: _setTab,
      ),
    );
  }
}

// ---------- 液态玻璃底栏：毛玻璃 + 长按/拖动滑动 ----------
// 做法按 iOS 26 液态玻璃底栏的通行方案：整条底栏是裁剪到圆角的毛玻璃
// （BackdropFilter 模糊 + 半透明底色 + 1px 高光描边），需要 extendBody
// 让页面内容滚到底栏后面才有东西可模糊；透镜（药丸）平时是玻璃胶囊，
// 长按或直接横拖可以抓住它跟着手指走、按速度拉伸，松手弹到最近的页，
// 页面只在松手那一刻切换。
class _LiquidGlassBar extends StatefulWidget {
  const _LiquidGlassBar({
    required this.tabIndex,
    required this.barHeight,
    required this.barIconSize,
    required this.scheme,
    required this.isDark,
    required this.onTabChanged,
  });

  final int tabIndex;
  final double barHeight;
  final double barIconSize;
  final ColorScheme scheme;
  final bool isDark;
  final void Function(int) onTabChanged;

  @override
  State<_LiquidGlassBar> createState() => _LiquidGlassBarState();
}

class _LiquidGlassBarState extends State<_LiquidGlassBar>
    with SingleTickerProviderStateMixin {
  // 格子顺序：日历/记录/首页/统计/我的；tabIndex → 格子位置。
  static const List<int> _slotOfTab = [2, 0, 1, 3, 4];
  static const List<int> _tabOfSlot = [1, 2, 0, 3, 4];

  late final AnimationController _slideController;
  late final AnimationController _barScaleController;
  late final Animation<double> _barScale;
  int _targetTab = 0;
  // 透镜静止时半宽 0.55 格（比格子略宽）。
  static const double _lensHalfW = 0.55;
  // 滑动动画的起跳状态（中心 + 半宽），目标永远是目标格中心。
  double _animFromCenter = 2.5;
  double _animFromHalfW = _lensHalfW;
  double _animToCenter = 2.5;

  bool _dragging = false;
  double _dragCenter = 2.5; // 手指位置（格子单位，格子中心 = p+0.5）
  double _dragStretch = 0; // 0..1，拖动速度带来的拉伸
  double _lastDragX = 0;
  DateTime _lastDragTime = DateTime.now();
  double _barWidth = 0;
  double _slotW = 0;

  @override
  void initState() {
    super.initState();
    _targetTab = widget.tabIndex;
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _barScaleController = AnimationController(
      vsync: this,
      // 大小变化平滑过渡：放大 300ms，恢复 30ms 带回弹，不生硬。
      duration: const Duration(milliseconds: 300),
      reverseDuration: const Duration(milliseconds: 30),
    );
    _barScale = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _barScaleController, curve: Curves.easeOutBack),
    );
    // 透镜滑到位后，底栏再弹回原来大小。
    _slideController.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_dragging) {
        _barScaleController.reverse();
      }
    });
  }

  @override
  void didUpdateWidget(covariant _LiquidGlassBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tabIndex != _targetTab) {
      _animateToTab(widget.tabIndex);
    }
  }

  @override
  void dispose() {
    _slideController.dispose();
    _barScaleController.dispose();
    super.dispose();
  }

  double _easeOutCubic(double t) => 1 - math.pow(1 - t, 3).toDouble();

  /// 底栏框在格子单位下的左右边（8px 内边距折算）。
  double get _frameInset => _slotW > 0 ? 8 / _slotW : 0.06;

  /// 透镜左右边：给定中心与半宽后，按底栏框收窄半宽，
  /// 透镜始终以中心对称、且不出框。
  (double, double) _lensEdges(double center, double halfW) {
    final inset = _frameInset;
    final maxHalf = math.min(center + inset, 5 + inset - center);
    final h = math.min(halfW, math.max(maxHalf, 0.1));
    return (center - h, center + h);
  }

  /// 当前透镜左右边（格子单位）：拖动时跟手指，动画时中心平移、
  /// 半宽中途对称鼓起，静止时停在当前页格子内——全程对称。
  (double, double) _pillEdges() {
    if (_dragging) {
      final halfW = _lensHalfW * (1 + 0.35 * _dragStretch);
      return _lensEdges(_dragCenter, halfW);
    }
    if (!_slideController.isAnimating) {
      return _lensEdges(_slotOfTab[_targetTab] + 0.5, _lensHalfW);
    }
    final u = _slideController.value;
    final e = _easeOutCubic(u);
    final center = _animFromCenter + (_animToCenter - _animFromCenter) * e;
    final halfW =
        _animFromHalfW +
        (_lensHalfW - _animFromHalfW) * e +
        _lensHalfW * 0.2 * math.sin(math.pi * u);
    return _lensEdges(center, halfW);
  }

  void _animateToTab(int tab) {
    final (curLeft, curRight) = _pillEdges();
    _animFromCenter = (curLeft + curRight) / 2;
    _animFromHalfW = (curRight - curLeft) / 2;
    _animToCenter = _slotOfTab[tab] + 0.5;
    _targetTab = tab;
    // 透镜滑动时，整个底栏一起放大。
    _barScaleController.forward();
    _slideController.forward(from: 0);
  }

  void _onTapTab(int tab) {
    if (tab == _targetTab && !_slideController.isAnimating) return;
    _animateToTab(tab);
    widget.onTabChanged(tab);
  }

  double _slotX(double localX) {
    if (_barWidth <= 0) return 2.5;
    final slotW = (_barWidth - 16) / 5;
    return ((localX - 8) / slotW).clamp(0.5, 4.5);
  }

  void _dragStart(double localX) {
    if (_dragging) return;
    HapticFeedback.selectionClick();
    // 透镜开始滑动时，整个底栏一起放大。
    _barScaleController.forward();
    setState(() {
      _dragging = true;
      _dragStretch = 0;
      _lastDragX = localX;
      _lastDragTime = DateTime.now();
      _dragCenter = _slotX(localX);
    });
  }

  void _dragUpdate(double localX) {
    if (!_dragging) return;
    final now = DateTime.now();
    final dt = now.difference(_lastDragTime).inMicroseconds / 1e6;
    final dx = localX - _lastDragX;
    final v = dt > 0.001 ? dx / dt : 0; // px/s
    final target = (v.abs() / 2500).clamp(0, 1);
    _lastDragX = localX;
    _lastDragTime = now;
    setState(() {
      _dragStretch = _dragStretch * 0.6 + target * 0.4;
      _dragCenter = _slotX(localX);
    });
  }

  void _dragEnd() {
    if (!_dragging) return;
    final nearestSlot = (_dragCenter - 0.5).round().clamp(0, 4);
    final targetTab = _tabOfSlot[nearestSlot];
    // _dragging 仍为 true 时起跳，起跳位置就是手指处的透镜位置。
    _animateToTab(targetTab);
    setState(() => _dragging = false);
    if (targetTab != widget.tabIndex) {
      HapticFeedback.selectionClick();
      widget.onTabChanged(targetTab);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = widget.scheme;
    final isDark = widget.isDark;
    final barTint = scheme.surface.withValues(alpha: 0.62);
    final rim = Colors.white.withValues(alpha: isDark ? 0.22 : 0.45);
    final lensRest = Colors.white.withValues(alpha: isDark ? 0.16 : 0.38);
    final lensDrag = Colors.white.withValues(alpha: isDark ? 0.08 : 0.22);

    return AnimatedBuilder(
      animation: _barScaleController,
      builder: (context, child) {
        return Transform.scale(
          scale: _barScale.value,
          alignment: Alignment.center,
          child: child,
        );
      },
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        height: widget.barHeight,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: LayoutBuilder(
          builder: (ctx, constraints) {
            _barWidth = constraints.maxWidth;
            final slotW = (_barWidth - 16) / 5;
            _slotW = slotW;
            return GestureDetector(
              onLongPressStart: (d) => _dragStart(d.localPosition.dx),
              onLongPressMoveUpdate: (d) => _dragUpdate(d.localPosition.dx),
              onLongPressEnd: (_) => _dragEnd(),
              onLongPressCancel: _dragEnd,
              onHorizontalDragStart: (d) => _dragStart(d.localPosition.dx),
              onHorizontalDragUpdate: (d) => _dragUpdate(d.localPosition.dx),
              onHorizontalDragEnd: (_) => _dragEnd(),
              onHorizontalDragCancel: _dragEnd,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // 毛玻璃底
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(30),
                      child: BackdropFilter(
                        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                        child: Container(
                          decoration: BoxDecoration(
                            color: barTint,
                            border: Border.all(color: rim, width: 1),
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.center,
                                colors: [
                                  Colors.white.withValues(
                                    alpha: isDark ? 0.10 : 0.22,
                                  ),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  // 液态透镜 + 图标行
                  AnimatedBuilder(
                    animation: _slideController,
                    builder: (ctx, _) {
                      final (left, right) = _pillEdges();
                      final lensCenter = (left + right) / 2;
                      // 透镜上下几乎贴满底栏（静止留 2px，拖动留 1px），
                      // 放大后的图标+文字才能整个被透镜包住。
                      final lensTop = _dragging ? 1.0 : 2.0;
                      final lensBottom = _dragging ? 1.0 : 2.0;
                      final lensH = widget.barHeight - lensTop - lensBottom;
                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(
                            left: 8 + left * slotW,
                            width: (right - left) * slotW,
                            top: lensTop,
                            bottom: lensBottom,
                            child: Container(
                              decoration: BoxDecoration(
                                color: _dragging ? lensDrag : lensRest,
                                borderRadius: BorderRadius.circular(lensH / 2),
                                border: Border.all(
                                  color: Colors.white.withValues(
                                    alpha: isDark ? 0.28 : 0.5,
                                  ),
                                  width: 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.10),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              _navSlot(
                                0,
                                1,
                                Icons.calendar_month_outlined,
                                '日历',
                                scheme,
                                left,
                                right,
                                lensCenter,
                              ),
                              _navSlot(
                                1,
                                2,
                                Icons.list_alt_outlined,
                                '记录',
                                scheme,
                                left,
                                right,
                                lensCenter,
                              ),
                              _navSlot(
                                2,
                                0,
                                Icons.home_outlined,
                                '首页',
                                scheme,
                                left,
                                right,
                                lensCenter,
                              ),
                              _navSlot(
                                3,
                                3,
                                Icons.bar_chart_outlined,
                                '统计',
                                scheme,
                                left,
                                right,
                                lensCenter,
                              ),
                              _navSlot(
                                4,
                                4,
                                Icons.account_circle_outlined,
                                '我的',
                                scheme,
                                left,
                                right,
                                lensCenter,
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _navSlot(
    int slot,
    int index,
    IconData icon,
    String label,
    ColorScheme scheme,
    double pillLeft,
    double pillRight,
    double lensCenter,
  ) {
    // 透镜盖住哪个格子中心，哪个图标就亮起（滑动经过时依次亮起）。
    final lit = pillLeft <= slot + 0.5 && slot + 0.5 <= pillRight;
    final color = lit ? scheme.primary : scheme.onSurfaceVariant;
    // 码头式放大：离透镜中心越近，图标+文字整列一起放大（最大 1.4 倍）。
    final proximity = (1 - (slot + 0.5 - lensCenter).abs()).clamp(0.0, 1.0);
    // 放大上限按透镜高度算，保证放大后的整列仍被透镜包住、不超出。
    final columnH = widget.barIconSize + 3 + 14;
    final maxScale = ((widget.barHeight - 6) / columnH).clamp(1.0, 1.4);
    final scale = 1.0 + (maxScale - 1.0) * proximity;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => _onTapTab(index),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Transform.scale(
              scale: scale,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: widget.barIconSize, color: color),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: lit ? FontWeight.bold : FontWeight.w600,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------- 切页过渡：淡入 + 微微上浮（MD3 Expressive 的弹簧式空间动效） ----------
class _PageTransition extends StatelessWidget {
  const _PageTransition({required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: active ? 1 : 0,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      child: AnimatedSlide(
        offset: active ? Offset.zero : const Offset(0, 0.015),
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        child: child,
      ),
    );
  }
}

// ---------- 数字滚动：数值变化时从旧值平滑滚到新值 ----------
class _AnimatedNumber extends StatelessWidget {
  const _AnimatedNumber({
    required this.value,
    required this.format,
    required this.style,
  });

  final double value;
  final String Function(double) format;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text(format(v), style: style),
    );
  }
}

// ---------- 弹簧按压：按下缩一点，松手弹性回弹（MD3 Expressive 动效） ----------
class _SpringPress extends StatefulWidget {
  const _SpringPress({required this.child});

  final Widget child;

  @override
  State<_SpringPress> createState() => _SpringPressState();
}

class _SpringPressState extends State<_SpringPress> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: Duration(milliseconds: _pressed ? 100 : 500),
        curve: _pressed ? Curves.easeOut : Curves.elasticOut,
        child: widget.child,
      ),
    );
  }
}

// ---------- 首页：打卡 ----------
class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.todayRecord,
    required this.checkedIn,
    required this.monthTotal,
    required this.monthDays,
    required this.weekTotal,
    required this.streak,
    required this.salary,
    required this.salaryCurrency,
    required this.salaryMonth,
    required this.onPrevSalaryMonth,
    required this.onNextSalaryMonth,
    required this.goal,
    required this.payDay,
    required this.onEditGoal,
    required this.onCheckIn,
    required this.onEditToday,
    required this.onGoCalendar,
    required this.onOpenSalary,
    required this.onRequestLeave,
    required this.bottomPadding,
  });

  final WorkRecord? todayRecord;
  final bool checkedIn;
  final double monthTotal;
  final int monthDays;
  final double weekTotal;
  final int streak;
  final SalarySummary salary;
  final String salaryCurrency;
  final DateTime salaryMonth;
  final VoidCallback onPrevSalaryMonth;
  final VoidCallback onNextSalaryMonth;
  final GoalSettings goal;
  // 方案里的入账日期（每月几号发薪）。
  final int payDay;
  final VoidCallback onEditGoal;
  final VoidCallback onCheckIn;
  final VoidCallback onEditToday;
  final VoidCallback onGoCalendar;
  final VoidCallback onOpenSalary;
  final VoidCallback onRequestLeave;
  final double bottomPadding;

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 6) return '夜深了';
    if (h < 9) return '早上好';
    if (h < 12) return '上午好';
    if (h < 14) return '中午好';
    if (h < 18) return '下午好';
    return '晚上好';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final hasHours = todayRecord != null && todayRecord!.hours > 0;
    final accentLight = Color.lerp(scheme.primary, Colors.white, 0.35)!;

    Widget miniCard(
      String label,
      double value,
      String Function(double) format,
    ) {
      return Expanded(
        child: Card(
          elevation: 0,
          color: scheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            child: Column(
              children: [
                _AnimatedNumber(
                  value: value,
                  format: format,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottomPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _GradientText(
            _greeting(),
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${now.month}月${now.day}日 星期${_weekdayNames[now.weekday - 1]}',
            style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          _SpringPress(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  colors: [scheme.primary, accentLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: scheme.primary.withValues(alpha: 0.28),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -28,
                    top: -32,
                    child: Container(
                      width: 130,
                      height: 130,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 62,
                    bottom: -46,
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              '今日打卡',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const Spacer(),
                            if (streak > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.22),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.local_fire_department_outlined,
                                      size: 13,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '连续 $streak 天',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (!checkedIn) ...[
                          const Text(
                            '今天还未打卡',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            '点一下就好，不用填工时',
                            style: TextStyle(color: Colors.white70),
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: onCheckIn,
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: scheme.primary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 12,
                              ),
                            ),
                            icon: const Icon(Icons.check_circle_outline),
                            label: const Text(
                              '打卡',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ] else if (!hasHours) ...[
                          const Text(
                            '今日已打卡',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            '还没记工时，点下面补记',
                            style: TextStyle(color: Colors.white70),
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: onEditToday,
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: scheme.primary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                            ),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text(
                              '补记工时',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ] else ...[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              _AnimatedNumber(
                                value: todayRecord!.hours,
                                format: _fmtHours,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 34,
                                  fontWeight: FontWeight.w900,
                                  height: 1.1,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: 6,
                                  left: 4,
                                ),
                                child: Text(
                                  checkedIn ? '小时 · 今日已打卡' : '小时 · 今日未打卡',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (todayRecord!.note.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              todayRecord!.note,
                              style: const TextStyle(color: Colors.white70),
                            ),
                          ],
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              FilledButton.icon(
                                onPressed: onEditToday,
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: scheme.primary,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 12,
                                  ),
                                ),
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                label: const Text(
                                  '修改打卡',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              if (!checkedIn) ...[
                                const SizedBox(width: 10),
                                FilledButton.icon(
                                  onPressed: onCheckIn,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: Colors.white.withValues(
                                      alpha: 0.25,
                                    ),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 12,
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.check_circle_outline,
                                    size: 18,
                                  ),
                                  label: const Text(
                                    '打卡',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              miniCard('本月总工时', monthTotal, (v) => '${_fmtHours(v)}h'),
              const SizedBox(width: 10),
              miniCard('本月已记', monthDays.toDouble(), (v) => '${v.round()}天'),
              const SizedBox(width: 10),
              miniCard('本周总工时', weekTotal, (v) => '${_fmtHours(v)}h'),
            ],
          ),
          const SizedBox(height: 16),
          _SalarySummaryCard(
            summary: salary,
            onTap: onOpenSalary,
            currency: salaryCurrency,
            month: salaryMonth,
            onPrevMonth: onPrevSalaryMonth,
            onNextMonth: onNextSalaryMonth,
          ),
          const SizedBox(height: 16),
          _GoalCard(
            goal: goal,
            currentIncome: salary.totalIncome,
            payDay: payDay,
            onEdit: onEditGoal,
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onRequestLeave,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    side: BorderSide(color: scheme.outlineVariant),
                  ),
                  icon: const Icon(Icons.event_busy_outlined),
                  label: const Text(
                    '请假',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onGoCalendar,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    side: BorderSide(color: scheme.outlineVariant),
                  ),
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: const Text(
                    '查看日历',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 首页“目标卡”：轮播式大卡（MD3 Carousel 风格，28 圆角 + 渐变底），
/// 顶部是目标名与标签，下方是 MD3 波浪进度条：未满时波浪流动，
/// 完成时变成直线。进度 = 本月总收入 ÷ 目标金额；到了发薪日定格。
class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.goal,
    required this.currentIncome,
    required this.payDay,
    required this.onEdit,
  });

  final GoalSettings goal;
  final double currentIncome;
  final int payDay;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    // 31 号在小月按月底算，跟方案的规则一致。
    final effectivePayDay = payDay.clamp(1, daysInMonth);
    final settled = now.day >= effectivePayDay;

    if (!goal.isSet) {
      return Card(
        elevation: 0,
        color: scheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              _StarBadge(icon: Icons.flag_outlined, color: scheme.primary),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '设立目标',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text('定一个本月收入目标，发薪后看进度', style: TextStyle(fontSize: 13)),
                  ],
                ),
              ),
              FilledButton(onPressed: onEdit, child: const Text('设立目标')),
            ],
          ),
        ),
      );
    }

    final progress = (currentIncome / goal.target).clamp(0.0, 1.0);
    final percent = (currentIncome / goal.target * 100).round();
    final reached = currentIncome >= goal.target;
    final remaining = goal.target - currentIncome;
    final daysLeft = effectivePayDay - now.day;
    final symbol = goal.symbol;
    // 卡片主色：用户在设立目标页选的颜色，不选则跟随主题主色。
    final baseColor = goal.goalColor ?? scheme.primary;
    // 未满：所选色 → 紫；完成：绿 → 青。
    final gradient = reached
        ? const LinearGradient(
            colors: [Color(0xFF16A34A), Color(0xFF0D9488)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
        : LinearGradient(
            colors: [
              baseColor,
              Color.lerp(baseColor, Colors.deepPurple, 0.45)!,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          );

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: gradient,
        boxShadow: [
          BoxShadow(
            color: baseColor.withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onEdit,
        child: Stack(
          children: [
            // 右上装饰圆（呼应薪资卡）。
            Positioned(
              right: -40,
              top: -40,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Icon(goal.icon, size: 20, color: Colors.white),
                      ),
                      const SizedBox(width: 10),
                      if (goal.tag.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            goal.tag,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      const Spacer(),
                      const Icon(
                        Icons.edit_outlined,
                        size: 18,
                        color: Colors.white70,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    goal.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (goal.note.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      goal.note,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '$symbol${_moneyShort(currentIncome)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '/ $symbol${_moneyShort(goal.target)}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '$percent%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // 波浪进度条：未满流动，完成变直线。
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: progress),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (ctx, value, _) {
                      return _WavyProgressBar(
                        progress: value,
                        reached: reached,
                        color: Colors.white,
                        trackColor: Colors.white.withValues(alpha: 0.25),
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          reached
                              ? '已达成，超出 $symbol${_moneyShort(-remaining)}'
                              : '还差 $symbol${_moneyShort(remaining)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          settled
                              ? '本月已到发薪日'
                              : '发薪日 每月$effectivePayDay日 · 还有$daysLeft天',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// MD3 Expressive 波浪进度条：未满时波浪流动，完成时变成直线。
class _WavyProgressBar extends StatefulWidget {
  const _WavyProgressBar({
    required this.progress,
    required this.reached,
    required this.color,
    required this.trackColor,
  });

  final double progress; // 0..1
  final bool reached;
  final Color color;
  final Color trackColor;

  @override
  State<_WavyProgressBar> createState() => _WavyProgressBarState();
}

class _WavyProgressBarState extends State<_WavyProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (!widget.reached) _controller.repeat();
  }

  @override
  void didUpdateWidget(_WavyProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reached) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (ctx, _) {
        return CustomPaint(
          size: const Size(double.infinity, 14),
          painter: _WavyProgressPainter(
            progress: widget.progress,
            reached: widget.reached,
            phase: _controller.value * math.pi * 2,
            color: widget.color,
            trackColor: widget.trackColor,
          ),
        );
      },
    );
  }
}

class _WavyProgressPainter extends CustomPainter {
  _WavyProgressPainter({
    required this.progress,
    required this.reached,
    required this.phase,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final bool reached;
  final double phase;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    // 轨道：整条直线。
    final trackPaint = Paint()
      ..color = trackColor
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(2, cy), Offset(size.width - 2, cy), trackPaint);
    if (progress <= 0) return;
    final fillW = (size.width - 4) * progress;
    final fillPaint = Paint()
      ..color = color
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    if (reached) {
      // 完成：直线。
      canvas.drawLine(Offset(2, cy), Offset(size.width - 2, cy), fillPaint);
      return;
    }
    // 未满：波浪线（正弦波，相位随动画流动）。
    final path = Path();
    const amplitude = 3.5;
    const wavelength = 22.0;
    final steps = (fillW / 2).ceil().clamp(1, 400);
    for (int i = 0; i <= steps; i++) {
      final x = 2 + fillW * i / steps;
      final y = cy + amplitude * math.sin(2 * math.pi * x / wavelength + phase);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, fillPaint);
  }

  @override
  bool shouldRepaint(_WavyProgressPainter old) {
    return progress != old.progress ||
        reached != old.reached ||
        phase != old.phase ||
        color != old.color ||
        trackColor != old.trackColor;
  }
}

/// 设立目标子页面（按 Streak“新建习惯”页的结构改：名称 + 备注 +
/// 目标金额/货币 + 标签 + 图标 + 颜色，底部悬浮保存；与目标无关的
/// 习惯项——类型、频率、时间、提醒、清单、难度、封面——已删去）。
class GoalSetupPage extends StatefulWidget {
  const GoalSetupPage({
    super.key,
    required this.initial,
    required this.onSave,
    this.onDelete,
  });

  final GoalSettings initial;
  final void Function(GoalSettings) onSave;
  final VoidCallback? onDelete;

  @override
  State<GoalSetupPage> createState() => _GoalSetupPageState();
}

class _GoalSetupPageState extends State<GoalSetupPage> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _noteCtrl;
  late final TextEditingController _customTagCtrl;
  late String _currency;
  late String _tag;
  late bool _customTag;
  late int _iconIndex;
  late int? _colorValue;

  static const _tagPresets = ['储蓄', '买房', '买车', '旅行', '还款', '应急'];

  @override
  void initState() {
    super.initState();
    final g = widget.initial;
    _nameCtrl = TextEditingController(text: g.name);
    _amountCtrl = TextEditingController(
      text: g.target > 0 ? _fmtHours(g.target) : '',
    );
    _noteCtrl = TextEditingController(text: g.note);
    _customTagCtrl = TextEditingController();
    _currency = g.currency;
    _tag = g.tag;
    _customTag = g.tag.isNotEmpty && !_tagPresets.contains(g.tag);
    if (_customTag) _customTagCtrl.text = g.tag;
    _iconIndex = g.iconIndex;
    _colorValue = g.colorValue;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    _customTagCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final target = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (target <= 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('目标金额请输入大于 0 的数字')));
      return;
    }
    widget.onSave(
      GoalSettings(
        name: _nameCtrl.text.trim().isEmpty ? '本月收入目标' : _nameCtrl.text.trim(),
        target: target,
        note: _noteCtrl.text.trim(),
        tag: _tag.trim(),
        currency: _currency,
        iconIndex: _iconIndex,
        colorValue: _colorValue,
      ),
    );
    Navigator.of(context).pop();
  }

  /// 打开调色盘二级页面（aurora_palette），自定目标卡颜色。
  void _openCustomColor() {
    final scheme = Theme.of(context).colorScheme;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => ColorPickerPage(
          title: '目标卡 · 颜色',
          initial: _colorValue == null ? scheme.primary : Color(_colorValue!),
          presets: _goalColorPresets,
          onPicked: (c) => setState(() => _colorValue = c.toARGB32()),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = _colorValue == null ? scheme.primary : Color(_colorValue!);
    final symbol = _goalCurrencies[_currency]?.symbol ?? '¥';

    Widget label(String text) {
      return Text(
        text,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: scheme.primary,
        ),
      );
    }

    return Scaffold(
      floatingActionButton: FilledButton.icon(
        onPressed: _save,
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: _bestOnColor(accent),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
        icon: const Icon(Icons.check, size: 20),
        label: const Text(
          '保存',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            110 + MediaQuery.of(context).padding.bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Icon(Icons.close, color: scheme.onSurface),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                '设立目标',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 20),
              // 顶部大徽章：所选图标实时预览。
              Center(
                child: _StarBadge(
                  icon: _goalIcons[_iconIndex],
                  color: accent,
                  size: 72,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _nameCtrl,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
                decoration: InputDecoration(
                  hintText: '例如：本月收入目标',
                  hintStyle: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                  border: UnderlineInputBorder(
                    borderSide: BorderSide(color: accent, width: 2),
                  ),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(
                      color: scheme.outlineVariant,
                      width: 2,
                    ),
                  ),
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: accent, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              label('备注'),
              const SizedBox(height: 8),
              TextField(
                controller: _noteCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: '选填备注',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              label('目标金额'),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _amountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        hintText: '例如 5000',
                        border: const OutlineInputBorder(),
                        prefixText: '$symbol ',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 118,
                    child: DropdownButtonFormField<String>(
                      // initialValue 只在首次生效，换货币后靠 key 强制重建。
                      key: ValueKey(_currency),
                      initialValue: _currency,
                      decoration: const InputDecoration(
                        labelText: '货币',
                        border: OutlineInputBorder(),
                      ),
                      items: _goalCurrencies.entries.map((e) {
                        return DropdownMenuItem<String>(
                          value: e.key,
                          child: Text('${e.value.symbol} ${e.key}'),
                        );
                      }).toList(),
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() => _currency = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              label('标签'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ..._tagPresets.map((t) {
                    final selected = !_customTag && _tag == t;
                    return FilterChip(
                      label: Text(t),
                      selected: selected,
                      onSelected: (_) {
                        setState(() {
                          _customTag = false;
                          _tag = selected ? '' : t;
                        });
                      },
                    );
                  }),
                  FilterChip(
                    label: const Text('+ 自定义'),
                    selected: _customTag,
                    onSelected: (_) {
                      setState(() => _customTag = !_customTag);
                    },
                  ),
                ],
              ),
              if (_customTag) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _customTagCtrl,
                  decoration: const InputDecoration(
                    hintText: '输入自定义标签',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) => _tag = v,
                ),
              ],
              const SizedBox(height: 24),
              label('图标'),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 6,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                ),
                itemCount: _goalIcons.length,
                itemBuilder: (ctx, i) {
                  final selected = i == _iconIndex;
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _iconIndex = i),
                    child: Container(
                      decoration: BoxDecoration(
                        color: selected
                            ? accent
                            : scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _goalIcons[i],
                        color: selected
                            ? _bestOnColor(accent)
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
              label('颜色'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilterChip(
                    label: const Text('跟随主题'),
                    selected: _colorValue == null,
                    onSelected: (_) {
                      setState(() => _colorValue = null);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  // 自定义颜色：选了预设以外的颜色时，把它单独显示在最前面，
                  // 点它可以再打开调色盘接着调。
                  if (_colorValue != null &&
                      !_goalColorPresets.any(
                        (c) => c.toARGB32() == _colorValue,
                      ))
                    InkWell(
                      onTap: _openCustomColor,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Color(_colorValue!),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: scheme.primary, width: 3),
                        ),
                        child: Icon(
                          Icons.check,
                          color: _bestOnColor(Color(_colorValue!)),
                          size: 20,
                        ),
                      ),
                    ),
                  ..._goalColorPresets.map((c) {
                    final selected = _colorValue == c.toARGB32();
                    return InkWell(
                      onTap: () => setState(() => _colorValue = c.toARGB32()),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: c,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? scheme.primary
                                : scheme.outlineVariant,
                            width: selected ? 3 : 1,
                          ),
                        ),
                        child: selected
                            ? Icon(
                                Icons.check,
                                color: _bestOnColor(c),
                                size: 20,
                              )
                            : null,
                      ),
                    );
                  }),
                  // 自定义：打开调色盘二级页面，可填 #RRGGBB。
                  InkWell(
                    onTap: _openCustomColor,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: scheme.outlineVariant,
                          width: 1.5,
                        ),
                      ),
                      child: Icon(
                        Icons.add,
                        color: scheme.onSurfaceVariant,
                        size: 22,
                      ),
                    ),
                  ),
                ],
              ),
              if (widget.onDelete != null) ...[
                const SizedBox(height: 28),
                OutlinedButton(
                  onPressed: () {
                    widget.onDelete!();
                    Navigator.of(context).pop();
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: scheme.error,
                    side: BorderSide(color: scheme.error),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    '删除目标',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Text(
                '进度按本月总收入计算；到了发薪日（方案里的入账日期），本月进度定格为最终结果。金额只换显示符号，不做汇率换算。',
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 首页薪资汇总卡（图一）：深蓝渐变，MD3。
/// 四行：出勤/休息/请假/加班天数；平时正班/平时加班/周末加班/节假日加班；
/// 正班收入/加班收入/补贴/扣款；底部总收入（眼睛可隐藏）。
class _SalarySummaryCard extends StatefulWidget {
  const _SalarySummaryCard({
    required this.summary,
    required this.onTap,
    this.currency = 'CNY',
    required this.month,
    required this.onPrevMonth,
    required this.onNextMonth,
  });

  final SalarySummary summary;
  final VoidCallback onTap;
  final String currency; // 薪资货币代码，显示金额符号用
  final DateTime month; // 正在看的月份
  final VoidCallback onPrevMonth;
  final VoidCallback onNextMonth;

  @override
  State<_SalarySummaryCard> createState() => _SalarySummaryCardState();
}

class _SalarySummaryCardState extends State<_SalarySummaryCard> {
  bool _hideTotal = false;

  String get _symbol => _goalCurrencies[widget.currency]?.symbol ?? '¥';

  String _money(double v) => '$_symbol${v.toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final s = widget.summary;
    final now = DateTime.now();
    final accentLight = Color.lerp(scheme.primary, Colors.white, 0.3)!;
    final isCurrentMonth =
        widget.month.year == now.year && widget.month.month == now.month;

    Widget cell(String value, String label) {
      return Expanded(
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
      );
    }

    Widget divider() {
      return Container(height: 1, color: Colors.white.withValues(alpha: 0.18));
    }

    return _SpringPress(
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: widget.onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              colors: [scheme.primary, accentLight],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: scheme.primary.withValues(alpha: 0.28),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                right: -28,
                top: -32,
                child: Container(
                  width: 130,
                  height: 130,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          '总览',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 6),
                        // 月份切换：点箭头只换月份，不跳去方案页。
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: widget.onPrevMonth,
                          child: const Padding(
                            padding: EdgeInsets.all(2),
                            child: Icon(
                              Icons.chevron_left,
                              color: Colors.white70,
                              size: 18,
                            ),
                          ),
                        ),
                        Text(
                          '${widget.month.year}年${widget.month.month}月',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: isCurrentMonth ? null : widget.onNextMonth,
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: Icon(
                              Icons.chevron_right,
                              color: isCurrentMonth
                                  ? Colors.white38
                                  : Colors.white70,
                              size: 18,
                            ),
                          ),
                        ),
                        const Spacer(),
                        const Icon(
                          Icons.chevron_right,
                          color: Colors.white70,
                          size: 18,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        cell('${s.attendanceDays}天', '出勤'),
                        cell('${s.restDays}天', '休息'),
                        cell('${s.leaveDays}天', '请假'),
                        cell('${s.overtimeDays}天', '加班'),
                        cell('${s.compLeaveDays}天', '调休'),
                      ],
                    ),
                    const SizedBox(height: 10),
                    divider(),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        cell('${_fmtHours(s.regularHours)}h', '平时正班'),
                        cell('${_fmtHours(s.otWeekdayHours)}h', '平时加班'),
                        cell('${_fmtHours(s.otWeekendHours)}h', '周末加班'),
                        cell('${_fmtHours(s.otHolidayHours)}h', '节假日加班'),
                      ],
                    ),
                    const SizedBox(height: 10),
                    divider(),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        cell(_money(s.regularIncome), '正班收入'),
                        cell(_money(s.otIncome), '加班收入'),
                        cell(_money(s.subsidy), '补贴'),
                        cell(_money(s.deduction), '扣款'),
                      ],
                    ),
                    if (s.pieceIncome > 0) ...[
                      const SizedBox(height: 10),
                      divider(),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Text(
                            '计件收入',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            _money(s.pieceIncome),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (s.deductionBreakdown.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      divider(),
                      const SizedBox(height: 10),
                      ...s.deductionBreakdown.map((entry) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              Text(
                                entry.$1,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                _hideTotal ? '****' : '-${_money(entry.$2)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          const Text(
                            '总收入',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            _hideTotal ? '****' : _money(s.totalIncome),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () =>
                                setState(() => _hideTotal = !_hideTotal),
                            child: Icon(
                              _hideTotal
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: Colors.white70,
                              size: 18,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (s.customDeduction > 0) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            const Text(
                              '实发',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              _hideTotal ? '****' : _money(s.netIncome),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 方案页（图二）：基本设置、正班薪资（新增）、加班薪资。
/// 改动即保存，回首页立刻能看到新的薪资汇总。
class SalarySchemePage extends StatefulWidget {
  const SalarySchemePage({
    super.key,
    required this.initial,
    required this.onChanged,
  });

  final SalarySettings initial;
  final void Function(SalarySettings) onChanged;

  @override
  State<SalarySchemePage> createState() => _SalarySchemePageState();
}

class _SalarySchemePageState extends State<SalarySchemePage> {
  late SalarySettings _s;
  late final TextEditingController _baseCtrl;
  late final TextEditingController _payDayCtrl;
  late final TextEditingController _regHoursCtrl;
  late final TextEditingController _regRateCtrl;
  late final TextEditingController _otWdCtrl;
  late final TextEditingController _otWeCtrl;
  late final TextEditingController _otHolCtrl;
  late final TextEditingController _subsidyCtrl;
  late final TextEditingController _deductionCtrl;
  late final TextEditingController _trialMonthsCtrl;
  late final TextEditingController _trialHoursCtrl;
  late final TextEditingController _trialSalaryCtrl;

  @override
  void initState() {
    super.initState();
    _s = widget.initial;
    String num(double v) =>
        v == v.truncateToDouble() ? v.toInt().toString() : v.toString();
    _baseCtrl = TextEditingController(text: num(_s.baseSalary));
    _payDayCtrl = TextEditingController(text: _s.payDay.toString());
    _regHoursCtrl = TextEditingController(text: num(_s.regularHours));
    _regRateCtrl = TextEditingController(
      text: _s.regularRate > 0 ? num(_s.regularRate) : '',
    );
    _otWdCtrl = TextEditingController(text: num(_s.otWeekday));
    _otWeCtrl = TextEditingController(text: num(_s.otWeekend));
    _otHolCtrl = TextEditingController(text: num(_s.otHoliday));
    _subsidyCtrl = TextEditingController(text: num(_s.subsidy));
    _deductionCtrl = TextEditingController(text: num(_s.deduction));
    _trialMonthsCtrl = TextEditingController(
      text: _s.trialMonths > 0 ? _s.trialMonths.toString() : '',
    );
    _trialHoursCtrl = TextEditingController(
      text: _s.trialDailyHours > 0 ? num(_s.trialDailyHours) : '',
    );
    _trialSalaryCtrl = TextEditingController(
      text: _s.trialBaseSalary > 0 ? num(_s.trialBaseSalary) : '',
    );
  }

  @override
  void dispose() {
    _baseCtrl.dispose();
    _payDayCtrl.dispose();
    _regHoursCtrl.dispose();
    _regRateCtrl.dispose();
    _otWdCtrl.dispose();
    _otWeCtrl.dispose();
    _otHolCtrl.dispose();
    _subsidyCtrl.dispose();
    _deductionCtrl.dispose();
    _trialMonthsCtrl.dispose();
    _trialHoursCtrl.dispose();
    _trialSalaryCtrl.dispose();
    super.dispose();
  }

  // 改了先只存本地，点右下角保存才真正生效。
  bool _dirty = false;

  void _update(SalarySettings next) {
    setState(() {
      _s = next;
      _dirty = true;
    });
  }

  void _save() {
    widget.onChanged(_s);
    setState(() => _dirty = false);
    Navigator.of(context).pop();
  }

  Future<void> _maybePop() async {
    if (!_dirty) {
      Navigator.of(context).pop();
      return;
    }
    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('有未保存的修改'),
        content: const Text('现在返回会丢掉刚才的修改，确定要放弃吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('继续编辑'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('放弃修改'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.of(context).pop();
  }

  double? _parse(String text) {
    final v = double.tryParse(text.trim());
    if (v == null || v < 0) return null;
    return v;
  }

  /// 选转正日期。
  Future<void> _pickRegularDate() async {
    final now = DateTime.now();
    final initial = _s.regularDateObj ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5),
      locale: const Locale('zh', 'CN'),
    );
    if (picked == null) return;
    final key =
        '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    _update(_s.copyWith(regularDate: key));
  }

  /// 新增或编辑一个自定义扣费项目。index 为 null = 新增。
  Future<void> _editDeduction(int? index) async {
    final existing = index == null ? null : _s.deductions[index];
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final valueCtrl = TextEditingController(
      text: existing == null
          ? ''
          : (existing.mode == 'ratio'
                ? (existing.value * 100).toString()
                : _moneyShort(existing.value)),
    );
    var mode = existing?.mode ?? 'ratio';
    final result = await showDialog<DeductionItem>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            return AlertDialog(
              title: Text(existing == null ? '添加扣费项目' : '编辑扣费项目'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: '项目名字',
                      hintText: '如 社保、个人所得税、五险一金',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment<String>(
                        value: 'ratio',
                        label: Text('按比率扣'),
                      ),
                      ButtonSegment<String>(
                        value: 'fixed',
                        label: Text('按固定数扣'),
                      ),
                    ],
                    selected: {mode},
                    onSelectionChanged: (sel) {
                      setState(() => mode = sel.first);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: valueCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: mode == 'ratio' ? '扣除比率' : '每月扣多少',
                      suffixText: mode == 'ratio' ? '%' : '元',
                      helperText: mode == 'ratio'
                          ? '按税前总收入算，如 8 就是扣 8%'
                          : '每月固定扣这个数',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('取消'),
                ),
                FilledButton(
                  onPressed: () {
                    final name = nameCtrl.text.trim();
                    final v = double.tryParse(valueCtrl.text.trim());
                    if (v == null || v < 0) return;
                    Navigator.of(ctx).pop(
                      DeductionItem(
                        name: name,
                        mode: mode,
                        value: mode == 'ratio' ? v / 100 : v,
                      ),
                    );
                  },
                  child: const Text('保存'),
                ),
              ],
            );
          },
        );
      },
    );
    nameCtrl.dispose();
    valueCtrl.dispose();
    if (result == null) return;
    final next = List<DeductionItem>.from(_s.deductions);
    if (index == null) {
      next.add(result);
    } else {
      next[index] = result;
    }
    _update(_s.copyWith(deductions: next));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bottomPadding = 24 + MediaQuery.of(context).padding.bottom;

    Widget sectionHead(IconData icon, String title) {
      return Row(
        children: [
          _StarBadge(icon: icon, color: scheme.primary, size: 36),
          const SizedBox(width: 10),
          Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
        ],
      );
    }

    Widget numField({
      required String label,
      required TextEditingController controller,
      required String suffix,
      String? helper,
      required void Function(double?) onParsed,
    }) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              suffixText: suffix,
              helperText: helper,
              helperMaxLines: 2,
            ),
            onChanged: (text) => onParsed(_parse(text)),
          ),
        ],
      );
    }

    Widget sectionCard({required List<Widget> children}) {
      return Card(
        elevation: 0,
        color: scheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      );
    }

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _maybePop();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('方案'), centerTitle: false),
        floatingActionButton: _dirty
            ? Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _save,
                  customBorder: const CircleBorder(),
                  child: SizedBox(
                    width: 64,
                    height: 64,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CustomPaint(
                          size: const Size(64, 64),
                          painter: _FlowerPainter(scheme.primary),
                        ),
                        Icon(
                          Icons.check,
                          size: 30,
                          color: _bestOnColor(scheme.primary),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : null,
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        body: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 8, 20, bottomPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              sectionHead(Icons.description_outlined, '基本设置'),
              const SizedBox(height: 10),
              sectionCard(
                children: [
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment<String>(
                        value: 'hourly',
                        label: Text('时薪'),
                        icon: Icon(Icons.schedule_outlined),
                      ),
                      ButtonSegment<String>(
                        value: 'fixed',
                        label: Text('固定月薪'),
                        icon: Icon(Icons.payments_outlined),
                      ),
                    ],
                    selected: {_s.salaryMode},
                    onSelectionChanged: (set) {
                      _update(_s.copyWith(salaryMode: set.first));
                    },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: numField(
                          label: '基本底薪',
                          controller: _baseCtrl,
                          suffix: '元/月',
                          onParsed: (v) {
                            if (v != null) {
                              _update(_s.copyWith(baseSalary: v));
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: numField(
                          label: '入账日期',
                          controller: _payDayCtrl,
                          suffix: '号',
                          onParsed: (v) {
                            if (v != null) {
                              final d = v.toInt().clamp(1, 31);
                              _update(_s.copyWith(payDay: d));
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  numField(
                    label: '平时时长',
                    controller: _regHoursCtrl,
                    suffix: '小时/天',
                    onParsed: (v) {
                      if (v != null && v > 0) {
                        _update(_s.copyWith(regularHours: v));
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '到达入账日期自动计入基本底薪，设为31号时小月按月底计入。',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              sectionHead(Icons.payments_outlined, '正班薪资'),
              const SizedBox(height: 10),
              sectionCard(
                children: [
                  if (_s.salaryMode == 'fixed')
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        '固定月薪模式：正班直接发基本底薪，不按小时算；加班与计件另外算。',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  numField(
                    label: '正班时薪',
                    controller: _regRateCtrl,
                    suffix: '元/小时',
                    helper: _s.regularRate > 0
                        ? null
                        : '自动：${_s.effectiveRegularRate.toStringAsFixed(2)} 元/小时（按底薪 ${_s.baseSalary.toStringAsFixed(0)} ÷ 21.75 ÷ 8 算）',
                    onParsed: (v) {
                      _update(_s.copyWith(regularRate: v ?? 0));
                    },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: numField(
                          label: '每月补贴',
                          controller: _subsidyCtrl,
                          suffix: '元',
                          onParsed: (v) {
                            if (v != null) {
                              _update(_s.copyWith(subsidy: v));
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: numField(
                          label: '每月扣款',
                          controller: _deductionCtrl,
                          suffix: '元',
                          onParsed: (v) {
                            if (v != null) {
                              _update(_s.copyWith(deduction: v));
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),
              sectionHead(Icons.schedule_outlined, '加班薪资'),
              const SizedBox(height: 10),
              sectionCard(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: numField(
                          label: '平时加班',
                          controller: _otWdCtrl,
                          suffix: '元/h',
                          onParsed: (v) {
                            if (v != null) {
                              _update(_s.copyWith(otWeekday: v));
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: numField(
                          label: '周末加班',
                          controller: _otWeCtrl,
                          suffix: '元/h',
                          onParsed: (v) {
                            if (v != null) {
                              _update(_s.copyWith(otWeekend: v));
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  numField(
                    label: '节假日加班',
                    controller: _otHolCtrl,
                    suffix: '元/h',
                    onParsed: (v) {
                      if (v != null) {
                        _update(_s.copyWith(otHoliday: v));
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 24),
              sectionHead(Icons.tune_outlined, '更多设置'),
              const SizedBox(height: 12),
              sectionCard(
                children: [
                  const Text(
                    '试用期',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: numField(
                          label: '试用期时长',
                          controller: _trialMonthsCtrl,
                          suffix: '个月',
                          helper: '0 或不填 = 没有试用期',
                          onParsed: (v) {
                            _update(
                              _s.copyWith(
                                trialMonths: v == null ? 0 : v.toInt(),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: numField(
                          label: '试用期每天工时',
                          controller: _trialHoursCtrl,
                          suffix: '小时/天',
                          helper: '不填 = 跟正班工时一样',
                          onParsed: (v) {
                            if (v != null) {
                              _update(_s.copyWith(trialDailyHours: v));
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  numField(
                    label: '试用期底薪',
                    controller: _trialSalaryCtrl,
                    suffix: '元/月',
                    helper: '不填 = 跟正班底薪一样；试用期正班时薪按这个底薪算',
                    onParsed: (v) {
                      if (v != null) {
                        _update(_s.copyWith(trialBaseSalary: v));
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '转正时间',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _pickRegularDate,
                              icon: const Icon(Icons.calendar_month_outlined),
                              label: Text(_s.regularDate ?? '选择转正日期'),
                            ),
                          ),
                          if (_s.regularDate != null) ...[
                            const SizedBox(width: 8),
                            IconButton(
                              tooltip: '清除转正日期',
                              onPressed: () =>
                                  _update(_s.copyWith(clearRegularDate: true)),
                              icon: const Icon(Icons.clear),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '转正日期之前按试用期算，之后按正班算；转正当月按正班算。',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),
                  const Text(
                    '税前 / 税后工资',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _s.salaryCurrency,
                    decoration: const InputDecoration(
                      labelText: '薪资货币',
                      border: OutlineInputBorder(),
                    ),
                    items: _goalCurrencies.entries.map((e) {
                      return DropdownMenuItem<String>(
                        value: e.key,
                        child: Text('${e.value.name}（${e.value.symbol}）'),
                      );
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) {
                        _update(_s.copyWith(salaryCurrency: v));
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '自定义扣费在下面设置：社保、个人所得税、五险一金等，每项可以按比率（占税前总收入）或固定数扣；扣完的实发会显示在总览卡上。',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    '自定义扣费项目',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  if (_s.deductions.isEmpty)
                    Text(
                      '还没有扣费项目，点下面添加。',
                      style: TextStyle(
                        fontSize: 13,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ..._s.deductions.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final it = entry.value;
                    final desc = it.mode == 'ratio'
                        ? '比率 ${((it.value * 100).toStringAsFixed(it.value * 100 == (it.value * 100).truncateToDouble() ? 0 : 2))}%'
                        : '固定 ${_moneyShort(it.value)} 元/月';
                    return Card(
                      elevation: 0,
                      color: scheme.surfaceContainerLow,
                      margin: const EdgeInsets.only(bottom: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        title: Text(
                          it.name.isEmpty ? '未命名' : it.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(desc),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: '编辑',
                              onPressed: () => _editDeduction(idx),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            IconButton(
                              tooltip: '删除',
                              onPressed: () {
                                final next = List<DeductionItem>.from(
                                  _s.deductions,
                                )..removeAt(idx);
                                _update(_s.copyWith(deductions: next));
                              },
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  OutlinedButton.icon(
                    onPressed: () => _editDeduction(null),
                    icon: const Icon(Icons.add),
                    label: const Text('添加扣费项目'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------- 我的页 ----------
class MyPage extends StatelessWidget {
  const MyPage({
    super.key,
    required this.username,
    required this.avatarColor,
    required this.avatarIconIndex,
    required this.avatarPath,
    required this.totalDays,
    required this.totalHours,
    required this.onEditProfile,
    required this.onOpenSettings,
    required this.onOpenAbout,
    required this.onShowDataSheet,
    required this.bottomPadding,
  });

  final String username;
  final Color avatarColor;
  final int avatarIconIndex;
  final String? avatarPath;
  final int totalDays;
  final double totalHours;
  final VoidCallback onEditProfile;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenAbout;
  final VoidCallback onShowDataSheet;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    Widget rowCard({
      required IconData icon,
      required String title,
      String? subtitle,
      Widget? trailing,
      VoidCallback? onTap,
    }) {
      return Card(
        elevation: 0,
        color: scheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.only(bottom: 12),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
          leading: _StarBadge(icon: icon, color: scheme.primary),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          subtitle: subtitle == null ? null : Text(subtitle),
          trailing: trailing,
          onTap: onTap,
        ),
      );
    }

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottomPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _GradientText(
            '我的',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 0,
            color: scheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            margin: EdgeInsets.zero,
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: onEditProfile,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: avatarColor,
                      backgroundImage: avatarPath != null
                          ? FileImage(File(avatarPath!))
                          : null,
                      child: avatarPath != null
                          ? null
                          : Icon(
                              _avatarIcons[avatarIconIndex %
                                  _avatarIcons.length],
                              size: 32,
                              color: _bestOnColor(avatarColor),
                            ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            username,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '已记录 $totalDays 天 · 累计 ${_fmtHours(totalHours)} 小时',
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          rowCard(
            icon: Icons.edit_outlined,
            title: '编辑资料',
            subtitle: '用户名与头像',
            trailing: const Icon(Icons.chevron_right),
            onTap: onEditProfile,
          ),
          rowCard(
            icon: Icons.settings_outlined,
            title: '设置',
            subtitle: '外观、日期气泡、统计图表、界面颜色',
            trailing: const Icon(Icons.chevron_right),
            onTap: onOpenSettings,
          ),
          rowCard(
            icon: Icons.storage,
            title: '数据管理',
            subtitle: '导出或导入全部数据',
            trailing: const Icon(Icons.chevron_right),
            onTap: onShowDataSheet,
          ),
          rowCard(
            icon: Icons.info_outline,
            title: '关于应用',
            trailing: Text(
              _appVersion,
              style: TextStyle(
                color: scheme.primary,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
            onTap: onOpenAbout,
          ),
        ],
      ),
    );
  }
}

// ---------- 关于页 ----------
class AboutPage extends StatelessWidget {
  const AboutPage({
    super.key,
    required this.onBack,
    required this.onShowDataSheet,
    required this.bottomPadding,
  });
  final VoidCallback onBack;
  final VoidCallback onShowDataSheet;
  final double bottomPadding;

  /// 打开外部链接（Star / 请喝咖啡），打不开就提示。
  Future<void> _openUrl(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('打不开这个链接')));
    }
  }

  /// 检查更新：目前没有更新服务器，显示当前版本。
  void _showCheckUpdate(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('检查更新'),
        content: Text('当前版本 $_appVersion\n已是最新版本。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }

  void _showTips(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('使用提示'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('1. 首页点“打卡”就能签到，不用填工时。'),
            SizedBox(height: 8),
            Text('2. 点日历上的日期，可以补记或修改工时。'),
            SizedBox(height: 8),
            Text('3. 设置里能换颜色、调气泡形状和字体大小。'),
            SizedBox(height: 8),
            Text('4. 数据管理里可以导出备份，换手机时再导入恢复。'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accentLight = Color.lerp(scheme.primary, Colors.white, 0.35)!;

    Widget actionButton({
      required IconData icon,
      required String label,
      required VoidCallback onTap,
    }) {
      return Expanded(
        child: Card(
          elevation: 0,
          color: scheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          margin: EdgeInsets.zero,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _StarBadge(icon: icon, color: scheme.primary, size: 36),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    Widget chip(String text) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: scheme.primary,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      );
    }

    // 关于页竖排栏目：一行一个。
    Widget aboutRow({
      required IconData icon,
      required String title,
      required String subtitle,
      required VoidCallback onTap,
    }) {
      return Card(
        elevation: 0,
        color: scheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.only(bottom: 10),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 4,
          ),
          leading: _StarBadge(icon: icon, color: scheme.primary),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          subtitle: Text(subtitle),
          trailing: Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
          onTap: onTap,
        ),
      );
    }

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottomPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: onBack,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Icon(Icons.arrow_back, color: scheme.onSurface),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Center(
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                gradient: LinearGradient(
                  colors: [scheme.primary, accentLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: scheme.primary.withValues(alpha: 0.35),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(Icons.schedule, size: 52, color: Colors.white),
            ),
          ),
          const SizedBox(height: 20),
          const Center(
            child: _GradientText(
              'Pea时',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(
              '致你认真工作的每一天。',
              style: TextStyle(
                fontSize: 16,
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            '做这个小本子，是想让记工时变得简单一点。不用注册，不用登录，没有广告，也不上传你的数据——所有记录都只存在你的手机里。每天点一下打卡，工时就记下了；想换个颜色、换个头像，随时都能改。希望它能帮你把每一天的工作，都记得清清楚楚。',
            style: TextStyle(
              fontSize: 16,
              height: 1.7,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              actionButton(
                icon: Icons.storage,
                label: '数据管理',
                onTap: onShowDataSheet,
              ),
              const SizedBox(width: 12),
              actionButton(
                icon: Icons.lightbulb_outline,
                label: '使用提示',
                onTap: () => _showTips(context),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              chip('免费'),
              const SizedBox(width: 8),
              chip('无广告'),
              const SizedBox(width: 8),
              chip('数据只在本地'),
            ],
          ),
          const SizedBox(height: 24),
          aboutRow(
            icon: Icons.article_outlined,
            title: '许可',
            subtitle: '开源组件许可',
            onTap: () => showLicensePage(
              context: context,
              applicationName: 'Pea时',
              applicationVersion: _appVersion,
            ),
          ),
          aboutRow(
            icon: Icons.star_outline,
            title: '去点个Star',
            subtitle: '给 Pea时 点个 Star',
            onTap: () => _openUrl(context, 'https://github.com/OprtsenLifksl'),
          ),
          aboutRow(
            icon: Icons.system_update_outlined,
            title: '检查更新',
            subtitle: '当前版本 $_appVersion',
            onTap: () => _showCheckUpdate(context),
          ),
          aboutRow(
            icon: Icons.local_cafe_outlined,
            title: '请开发者喝杯咖啡',
            subtitle: 'USDT-TRC20 收款地址',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (ctx) => const CoffeePage()),
              );
            },
          ),
          const SizedBox(height: 28),
          const Center(
            child: Text('由@OprtsenLifksl制作', style: TextStyle(fontSize: 15)),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              _appVersion,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Pea时是一款本地应用，所有数据仅保存在你的手机上，不上传、不追踪、不分享。备份文件由你自己保管。',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: scheme.onSurfaceVariant,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- 请开发者喝杯咖啡页：Liberapay 捐赠按钮 ----------
// 按钮按 Liberapay 挂件的中文版本地画（黄底 + lp + 捐赠），不联网也能显示；
// 点它打开 https://liberapay.com/OraclTor/donate。

class CoffeePage extends StatelessWidget {
  const CoffeePage({super.key});

  static const String _donateUrl = 'https://liberapay.com/OraclTor/donate';

  Future<void> _openDonate(BuildContext context) async {
    final uri = Uri.parse(_donateUrl);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('打不开这个链接')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('请开发者喝杯咖啡'), centerTitle: false),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            Center(
              child: Text(
                '喜欢 Pea时，就请开发者喝杯咖啡吧',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 20),
            // Liberapay 捐赠按钮（按截图里的中文版本地画：黄底 + lp + 捐赠），
            // 不联网也能显示，点它打开捐赠页。
            Center(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _openDonate(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF6C915),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.18),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Text(
                          'lp',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            fontStyle: FontStyle.italic,
                            color: Color(0xFF1A1A1A),
                          ),
                        ),
                        SizedBox(width: 8),
                        Text(
                          '捐赠',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1A1A1A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: TextButton(
                onPressed: () => _openDonate(context),
                child: const Text('在 Liberapay 上捐赠'),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '点上面的按钮会打开 Liberapay 捐赠页（OraclTor），在浏览器里完成捐赠。',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: scheme.onSurfaceVariant,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.open_in_new_outlined),
              title: const Text('GitHub Sponsors'),
              subtitle: const Text('也可以通过 GitHub 支持开发者'),
              onTap: () async {
                final uri = Uri.parse(
                  'https://github.com/sponsors/OprtsenLifksl',
                );
                if (!await launchUrl(
                  uri,
                  mode: LaunchMode.externalApplication,
                )) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(const SnackBar(content: Text('打不开这个链接')));
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- WebDAV 页（数据管理 → WebDAV） ----------
// 字段按 MT 管理器的“添加 WebDav”：URL、用户名、密码、自定义 UA、
// 初始路径、备注、信任所有 HTTPS 证书、启用多线程传输。
// 测试/上传/恢复用的是当前填写的内容；点“保存”才会记住设置。
// 密码只存在你的手机上。侧拉栏隐藏地址、缩略图选项是 MT 管理器
// 自己的界面选项，本 App 没有侧拉栏和文件缩略图，所以没加。
class WebDavPage extends StatefulWidget {
  const WebDavPage({
    super.key,
    required this.initial,
    required this.onSave,
    required this.onBuildBackupJson,
    required this.onRestoreJson,
  });

  final WebDavSettings initial;
  final ValueChanged<WebDavSettings> onSave;
  final Future<String> Function() onBuildBackupJson;
  final Future<bool> Function(String text) onRestoreJson;

  @override
  State<WebDavPage> createState() => _WebDavPageState();
}

class _WebDavPageState extends State<WebDavPage> {
  late final TextEditingController _url;
  late final TextEditingController _username;
  late final TextEditingController _password;
  late final TextEditingController _userAgent;
  late final TextEditingController _initialPath;
  late final TextEditingController _remark;
  late bool _trustAllCerts;
  late bool _multiThread;
  bool _showPassword = false;
  bool _busy = false;
  String? _status;
  bool _statusOk = false;

  @override
  void initState() {
    super.initState();
    final s = widget.initial;
    _url = TextEditingController(text: s.url);
    _username = TextEditingController(text: s.username);
    _password = TextEditingController(text: s.password);
    _userAgent = TextEditingController(text: s.userAgent);
    _initialPath = TextEditingController(text: s.initialPath);
    _remark = TextEditingController(text: s.remark);
    _trustAllCerts = s.trustAllCerts;
    _multiThread = s.multiThread;
  }

  @override
  void dispose() {
    _url.dispose();
    _username.dispose();
    _password.dispose();
    _userAgent.dispose();
    _initialPath.dispose();
    _remark.dispose();
    super.dispose();
  }

  /// 当前填写的设置（测试/上传/恢复都用它，不用先保存）。
  WebDavSettings get _current => WebDavSettings(
    url: _url.text.trim(),
    username: _username.text.trim(),
    password: _password.text,
    userAgent: _userAgent.text.trim(),
    initialPath: _initialPath.text.trim(),
    remark: _remark.text.trim(),
    trustAllCerts: _trustAllCerts,
    multiThread: _multiThread,
  );

  void _setStatus(String msg, bool ok) {
    setState(() {
      _status = msg;
      _statusOk = ok;
    });
  }

  Future<void> _test() async {
    if (_busy) return;
    setState(() => _busy = true);
    final (ok, msg) = await WebDavClient.test(_current);
    if (!mounted) return;
    setState(() => _busy = false);
    _setStatus(msg, ok);
  }

  Future<void> _upload() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final json = await widget.onBuildBackupJson();
      final t = DateTime.now();
      final name =
          'work_hours_backup_${t.year}${t.month.toString().padLeft(2, '0')}${t.day.toString().padLeft(2, '0')}_${t.hour.toString().padLeft(2, '0')}${t.minute.toString().padLeft(2, '0')}.json';
      final (ok, msg) = await WebDavClient.upload(
        _current,
        name,
        utf8.encode(json),
      );
      if (!mounted) return;
      setState(() => _busy = false);
      _setStatus(msg, ok);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _setStatus('生成备份失败，请重试', false);
    }
  }

  Future<void> _restore() async {
    if (_busy) return;
    setState(() => _busy = true);
    final (ok, names, msg) = await WebDavClient.listBackups(_current);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) {
      _setStatus(msg, false);
      return;
    }
    if (names.isEmpty) {
      _setStatus('服务器上没有备份文件', false);
      return;
    }
    final picked = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('选择备份'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: names.length,
            itemBuilder: (c, i) => ListTile(
              title: Text(names[i]),
              onTap: () => Navigator.of(ctx).pop(names[i]),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
        ],
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _busy = true);
    final (bytes, err) = await WebDavClient.download(_current, picked);
    if (bytes == null) {
      if (!mounted) return;
      setState(() => _busy = false);
      _setStatus(err, false);
      return;
    }
    final applied = await widget.onRestoreJson(utf8.decode(bytes));
    if (!mounted) return;
    setState(() => _busy = false);
    _setStatus(applied ? '已从 WebDAV 恢复：$picked' : '恢复失败：文件无效或已损坏', applied);
  }

  void _save() {
    widget.onSave(_current);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('WebDAV'), centerTitle: false),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '服务器',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _url,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'URL',
                hintText: 'https://dav.xxx.com:443/dav',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _username,
              decoration: const InputDecoration(
                labelText: '用户名（可空）',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _password,
              obscureText: !_showPassword,
              decoration: InputDecoration(
                labelText: '密码（可空）',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: Icon(
                    _showPassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  onPressed: () {
                    setState(() => _showPassword = !_showPassword);
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _userAgent,
              decoration: const InputDecoration(
                labelText: '自定义 UA（可空）',
                hintText: '不填用默认 UA',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _initialPath,
              decoration: const InputDecoration(
                labelText: '初始路径（可空）',
                hintText: '例如 /backup，不填放根目录',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _remark,
              decoration: const InputDecoration(
                labelText: '备注（可空）',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              '选项',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '信任所有 HTTPS 证书',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text('自签证书也接受', style: TextStyle(fontSize: 12)),
                          ],
                        ),
                      ),
                      Switch(
                        value: _trustAllCerts,
                        onChanged: (v) {
                          setState(() => _trustAllCerts = v);
                        },
                      ),
                    ],
                  ),
                  Divider(color: scheme.outlineVariant),
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '启用多线程传输',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '备份是单个小文件，开关不影响速度',
                              style: TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _multiThread,
                        onChanged: (v) {
                          setState(() => _multiThread = v);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _test,
                    icon: const Icon(Icons.wifi_tethering_outlined, size: 18),
                    label: const Text('测试'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _upload,
                    icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                    label: const Text('上传备份'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: _busy ? null : _restore,
              icon: const Icon(Icons.cloud_download_outlined, size: 18),
              label: const Text('从 WebDAV 恢复'),
            ),
            if (_status != null) ...[
              const SizedBox(height: 16),
              Text(
                _status!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _statusOk ? scheme.primary : scheme.error,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              '密码只存在你的手机上，换手机需重填。',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: FilledButton(
            onPressed: _busy ? null : _save,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: const Text('保存', style: TextStyle(fontSize: 16)),
          ),
        ),
      ),
    );
  }
}

// ---------- 裁剪头像（应用内裁剪，纯 Dart 实现，不用系统裁剪） ----------
class CropAvatarPage extends StatefulWidget {
  const CropAvatarPage({super.key, required this.picked});

  final XFile picked;

  @override
  State<CropAvatarPage> createState() => _CropAvatarPageState();
}

class _CropAvatarPageState extends State<CropAvatarPage> {
  Size? _imageSize;
  double _scale = 1.0;
  Offset _offset = Offset.zero;
  double _startScale = 1.0;
  Offset _startOffset = Offset.zero;
  double _squareSize = 300;
  bool _processing = false;
  ImageStream? _imageStream;
  late final ImageStreamListener _imageListener;

  @override
  void initState() {
    super.initState();
    _imageListener = ImageStreamListener((info, _) {
      if (mounted) {
        setState(() {
          _imageSize = Size(
            info.image.width.toDouble(),
            info.image.height.toDouble(),
          );
        });
      }
    });
    _imageStream = FileImage(
      File(widget.picked.path),
    ).resolve(ImageConfiguration.empty);
    _imageStream!.addListener(_imageListener);
  }

  @override
  void dispose() {
    _imageStream?.removeListener(_imageListener);
    super.dispose();
  }

  /// 图片按 cover 铺满正方形时的基础缩放。
  double get _base {
    final s = _imageSize;
    if (s == null) return 1;
    return math.max(_squareSize / s.width, _squareSize / s.height);
  }

  Offset _clampOffset(Offset o, double scale) {
    final s = _imageSize;
    if (s == null) return o;
    final dw = s.width * _base * scale;
    final dh = s.height * _base * scale;
    final maxX = math.max((dw - _squareSize) / 2, 0);
    final maxY = math.max((dh - _squareSize) / 2, 0);
    return Offset(
      o.dx.clamp(-maxX, maxX).toDouble(),
      o.dy.clamp(-maxY, maxY).toDouble(),
    );
  }

  Future<void> _finish() async {
    final s = _imageSize;
    if (s == null || _processing) return;
    setState(() => _processing = true);
    try {
      final bytes = await widget.picked.readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) throw Exception('decode failed');
      final k = _scale * _base;
      final iw = s.width, ih = s.height;
      final x0 = (0 - _squareSize / 2 - _offset.dx) / k + iw / 2;
      final y0 = (0 - _squareSize / 2 - _offset.dy) / k + ih / 2;
      final w = _squareSize / k;
      final x = x0.clamp(0, iw - 1).round();
      final y = y0.clamp(0, ih - 1).round();
      final cw = w.round().clamp(1, (iw - x).round());
      final ch = w.round().clamp(1, (ih - y).round());
      final cropped = img.copyCrop(decoded, x: x, y: y, width: cw, height: ch);
      final out = img.encodeJpg(cropped, quality: 85);
      final dir = await getApplicationDocumentsDirectory();
      // 清掉旧的临时头像，并用唯一文件名，避免 FileImage 按路径缓存旧图。
      for (final f in dir.listSync()) {
        if (f is File && f.path.contains('avatar_tmp_')) {
          try {
            await f.delete();
          } catch (_) {}
        }
      }
      final tmp = File(
        '${dir.path}/avatar_tmp_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      await tmp.writeAsBytes(out);
      await FileImage(tmp).evict();
      if (!mounted) return;
      Navigator.of(context).pop(tmp.path);
    } catch (_) {
      if (!mounted) return;
      setState(() => _processing = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('裁剪失败，请换一张图片试试')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final width = MediaQuery.of(context).size.width;
    _squareSize = math.min(width - 40, 420);
    final s = _imageSize;

    return Scaffold(
      appBar: AppBar(
        title: const Text('裁剪头像'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          TextButton(
            onPressed: _processing ? null : _finish,
            child: _processing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text(
                    '完成',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
          ),
        ],
      ),
      body: s == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                const SizedBox(height: 24),
                Center(
                  child: SizedBox(
                    width: _squareSize,
                    height: _squareSize,
                    child: GestureDetector(
                      onScaleStart: (_) {
                        _startScale = _scale;
                        _startOffset = _offset;
                      },
                      onScaleUpdate: (details) {
                        final newScale = (_startScale * details.scale)
                            .clamp(1.0, 5.0)
                            .toDouble();
                        final focal =
                            details.localFocalPoint -
                            Offset(_squareSize / 2, _squareSize / 2);
                        final factor = newScale / _startScale;
                        var newOffset =
                            focal +
                            (_startOffset - focal) * factor +
                            details.focalPointDelta;
                        newOffset = _clampOffset(newOffset, newScale);
                        setState(() {
                          _scale = newScale;
                          _offset = newOffset;
                        });
                      },
                      child: ClipRect(
                        child: Stack(
                          children: [
                            Center(
                              child: Transform.translate(
                                offset: _offset,
                                child: Transform.scale(
                                  scale: _scale,
                                  child: SizedBox(
                                    width: s.width * _base,
                                    height: s.height * _base,
                                    child: Image.file(
                                      File(widget.picked.path),
                                      width: s.width * _base,
                                      height: s.height * _base,
                                      fit: BoxFit.fill,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            CustomPaint(
                              painter: _CropGridPainter(),
                              size: Size(_squareSize, _squareSize),
                            ),
                            Container(
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  '拖动或双指缩放，调整头像位置',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => setState(() {
                    _scale = 1.0;
                    _offset = Offset.zero;
                  }),
                  child: const Text('重置'),
                ),
              ],
            ),
    );
  }
}

class _CropGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..strokeWidth = 1;
    for (int i = 1; i <= 2; i++) {
      final x = size.width * i / 3;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

// ---------- 编辑资料：用户名 + 头像 ----------
class ProfileEditorSheet extends StatefulWidget {
  const ProfileEditorSheet({
    super.key,
    required this.username,
    required this.avatarColor,
    required this.avatarIconIndex,
    required this.avatarPath,
    required this.onSave,
  });

  final String username;
  final Color avatarColor;
  final int avatarIconIndex;
  final String? avatarPath;
  final void Function(
    String username,
    Color color,
    int iconIndex, {
    String? avatarPath,
    bool removeAvatar,
  })
  onSave;

  @override
  State<ProfileEditorSheet> createState() => _ProfileEditorSheetState();
}

class _ProfileEditorSheetState extends State<ProfileEditorSheet> {
  late final TextEditingController _nameController;
  late Color _color;
  late int _iconIndex;
  String? _avatarPath;
  bool _removeAvatar = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.username);
    _color = widget.avatarColor;
    _iconIndex = widget.avatarIconIndex;
    _avatarPath = widget.avatarPath;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null || !mounted) return;
    final tmpPath = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => CropAvatarPage(picked: picked)),
    );
    if (tmpPath == null || !mounted) return;
    setState(() {
      _avatarPath = tmpPath;
      _removeAvatar = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: scheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: _color,
                backgroundImage: _avatarPath != null
                    ? FileImage(File(_avatarPath!))
                    : null,
                child: _avatarPath != null
                    ? null
                    : Icon(
                        _avatarIcons[_iconIndex % _avatarIcons.length],
                        size: 34,
                        color: _bestOnColor(_color),
                      ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Text(
                  '编辑资料',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _pickAvatar,
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: const Text('从相册选择'),
              ),
            ],
          ),
          if (_avatarPath != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => setState(() {
                  _avatarPath = null;
                  _removeAvatar = true;
                }),
                child: const Text('移除头像'),
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: '用户名',
              hintText: 'user',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          const Text('头像颜色', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: _avatarColors.map((c) {
              final selected = c.toARGB32() == _color.toARGB32();
              return InkWell(
                onTap: () => setState(() => _color = c),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected ? scheme.primary : scheme.outlineVariant,
                      width: selected ? 3 : 1,
                    ),
                    boxShadow: selected
                        ? [
                            BoxShadow(
                              color: scheme.primary.withValues(alpha: 0.35),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: selected
                      ? Icon(Icons.check, color: _bestOnColor(c), size: 20)
                      : null,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          const Text('头像图标', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: List.generate(_avatarIcons.length, (i) {
              final selected = i == _iconIndex;
              return InkWell(
                onTap: () => setState(() => _iconIndex = i),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: selected
                        ? scheme.primaryContainer
                        : scheme.surfaceContainerHighest,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected ? scheme.primary : scheme.outlineVariant,
                      width: selected ? 2 : 1,
                    ),
                  ),
                  child: Icon(
                    _avatarIcons[i],
                    color: selected ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () {
              final name = _nameController.text.trim();
              widget.onSave(
                name.isEmpty ? 'user' : name,
                _color,
                _iconIndex,
                avatarPath: _avatarPath,
                removeAvatar: _removeAvatar,
              );
              Navigator.of(context).pop();
            },
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: const Text(
              '保存',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- 日历页 ----------
// CalendarPage — Material Design 3 精简版
// 用法：在 main.dart 中用本文件的整个 CalendarPage class 替换旧 class。
// 保留原有构造参数与回调；继续依赖 main.dart 中的 WorkRecord、_dateKey、
// _dateOnly、_fmtHours、_moneyShort、_recordDetail、_recordTrailing、_dayLabel、
// _weekdayNames 等定义，以及项目现有的 Flutter / lunar imports。

class CalendarPage extends StatelessWidget {
  const CalendarPage({
    super.key,
    required this.records,
    required this.checkedIn,
    required this.viewMonth,
    required this.selectedDay,
    required this.streak,
    required this.monthTotal,
    required this.weekTotal,
    required this.monthDays,
    required this.onPrevMonth,
    required this.onNextMonth,
    required this.monthRecords,
    required this.bubbleRoundness,
    required this.dayIncome,
    required this.displayMode,
    required this.onDisplayModeChanged,
    required this.viewMode,
    required this.onViewModeChanged,
    required this.multiSelect,
    required this.onMultiSelectChanged,
    required this.multiSelected,
    required this.onClearMultiSelected,
    required this.onDeleteMultiSelected,
    required this.onViewAllRecords,
    required this.holidayColor,
    required this.bubbleColor,
    required this.bubbleTextColor,
    required this.bubbleSize,
    required this.bubbleFontSize,
    required this.bubbleShape,
    required this.cellBorderColor,
    required this.cellBorderWidth,
    required this.showCellBorder,
    required this.onSelectDay,
    required this.onEditRecord,
    required this.onJumpToMonth,
    required this.bottomPadding,
  });

  final Map<String, WorkRecord> records;
  final Set<String> checkedIn;
  final DateTime viewMonth;
  final DateTime? selectedDay;
  final int streak;
  final double monthTotal;
  final double weekTotal;
  final int monthDays;
  final VoidCallback onPrevMonth;
  final VoidCallback onNextMonth;
  final List<MapEntry<DateTime, WorkRecord>> monthRecords;
  final double bubbleRoundness;
  final Map<String, double> dayIncome;
  final String displayMode;
  final ValueChanged<String> onDisplayModeChanged;
  // 视图：'grid'=日历格子，'list'=本月记录列表。
  final String viewMode;
  final ValueChanged<String> onViewModeChanged;
  // 多选模式 + 已勾选日期（yyyy-MM-dd）。
  final bool multiSelect;
  final ValueChanged<bool> onMultiSelectChanged;
  final Set<String> multiSelected;
  final VoidCallback onClearMultiSelected;
  final VoidCallback onDeleteMultiSelected;
  // “查看全部”跳到记录页。
  final VoidCallback onViewAllRecords;
  final Color holidayColor;
  // 气泡颜色 / 气泡字体颜色：null = 跟随原来的按类型配色；气泡大小/字体大小。
  final Color? bubbleColor;
  final Color? bubbleTextColor;
  final double bubbleSize;
  final double bubbleFontSize;
  // 气泡形状：0 长方形 ~ 1 圆形（全圆角），默认 1。
  final double bubbleShape;
  // 日历格子描边：颜色（null=跟随主题默认）、粗细、是否显示。
  final Color? cellBorderColor;
  final double cellBorderWidth;
  final bool showCellBorder;
  final void Function(DateTime) onSelectDay;
  final void Function(DateTime) onEditRecord;
  final ValueChanged<DateTime> onJumpToMonth;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final showMultiBar = multiSelect && multiSelected.isNotEmpty;

    return Stack(
      children: [
        SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 12, 20, bottomPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 标题行：大“日历”+“2026年11月”胶囊（可点开月份选择器）+ 左右切换。
              _buildHeader(context, scheme),
              const SizedBox(height: 14),
              // 切换行：收入/工时分段 + 视图切换 + 多选。
              _buildToolbar(context, scheme),
              const SizedBox(height: 12),
              // 本月汇总横幅。
              _buildBanner(scheme),
              const SizedBox(height: 12),
              if (viewMode == 'grid') ...[
                // 星期行：单字。
                Row(
                  children: _weekdayNames.map((day) {
                    return Expanded(
                      child: Center(
                        child: Text(
                          day,
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                _buildCalendar(context, scheme),
                const SizedBox(height: 20),
                // 本月记录。
                _buildRecordsHeader(scheme),
                const SizedBox(height: 10),
                if (monthRecords.isEmpty)
                  _buildEmptyRecords(scheme)
                else
                  ...monthRecords.map(
                    (entry) => _buildRecordTile(entry, scheme),
                  ),
              ] else ...[
                // 列表视图：本月记录列表。
                if (monthRecords.isEmpty)
                  _buildEmptyRecords(scheme)
                else
                  ...monthRecords.map(
                    (entry) => _buildRecordTile(entry, scheme),
                  ),
              ],
              if (showMultiBar) const SizedBox(height: 76),
            ],
          ),
        ),
        if (showMultiBar)
          Positioned(
            left: 16,
            right: 16,
            // 抬到底栏上面：bottomPadding = 底栏高 + 80 + 安全区，
            // 底栏顶在（底栏高 + 安全区），这里留 12px 空隙。
            bottom: bottomPadding - 68,
            child: _buildMultiBar(scheme),
          ),
      ],
    );
  }

  /// 标题行：大“日历”+“2026年11月”胶囊（可点开月份选择器）+ 左右切换。
  Widget _buildHeader(BuildContext context, ColorScheme scheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              '日历',
              style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
            ),
            const Spacer(),
            // 右上角“连续打卡”小胶囊。
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '连续打卡 $streak 天',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // “2026年11月”胶囊 + 左右切换。
        Row(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _pickMonth(context),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${viewMonth.year}年${viewMonth.month}月',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            _monthNavButton(scheme, Icons.chevron_left_rounded, onPrevMonth),
            const SizedBox(width: 6),
            _monthNavButton(scheme, Icons.chevron_right_rounded, onNextMonth),
          ],
        ),
      ],
    );
  }

  Widget _monthNavButton(
    ColorScheme scheme,
    IconData icon,
    VoidCallback onTap,
  ) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 20, color: scheme.onSurface),
      ),
    );
  }

  /// 切换行：收入/工时分段 + 视图切换 + 多选。
  Widget _buildToolbar(BuildContext context, ColorScheme scheme) {
    Widget segButton(String label, String value) {
      final selected = displayMode == value;
      return InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => onDisplayModeChanged(value),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? scheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    }

    Widget viewIcon(IconData icon, String value) {
      final selected = viewMode == value;
      return InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => onViewModeChanged(value),
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: selected ? scheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            size: 19,
            color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
          ),
        ),
      );
    }

    return Row(
      children: [
        // 左侧：收入/工时 分段。
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [segButton('工时', 'hours'), segButton('收入', 'income')],
          ),
        ),
        const Spacer(),
        // 右侧：视图切换（列表/格子）+ 多选。
        viewIcon(Icons.menu_rounded, 'list'),
        const SizedBox(width: 2),
        viewIcon(Icons.grid_view_rounded, 'grid'),
        const SizedBox(width: 6),
        Text(
          '多选',
          style: TextStyle(
            color: scheme.onSurface,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        Transform.scale(
          scale: 0.85,
          child: Switch(value: multiSelect, onChanged: onMultiSelectChanged),
        ),
      ],
    );
  }

  /// 多选底部悬浮条：已选天数 + 清除 + 删除。
  Widget _buildMultiBar(ColorScheme scheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.inverseSurface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Text(
            '已选 ${multiSelected.length} 天',
            style: TextStyle(
              color: scheme.onInverseSurface,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const Spacer(),
          TextButton(
            onPressed: onClearMultiSelected,
            child: Text('清除', style: TextStyle(color: scheme.onInverseSurface)),
          ),
          const SizedBox(width: 4),
          FilledButton(
            onPressed: onDeleteMultiSelected,
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }

  /// “X月记录”标题行：左侧绿竖条 + 查看全部。
  Widget _buildRecordsHeader(ColorScheme scheme) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: scheme.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '${viewMonth.month}月记录',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const Spacer(),
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onViewAllRecords,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '查看全部',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: scheme.primary,
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: scheme.primary,
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 本月无记录时的空状态卡片。
  Widget _buildEmptyRecords(ColorScheme scheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.event_note_outlined,
            size: 26,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(height: 8),
          Text(
            '本月还没有记录',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '点击日历上的日期即可添加',
            style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Future<void> _pickMonth(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(viewMonth.year, viewMonth.month, 1),
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(2035, 12, 31),
    );
    if (picked != null) onJumpToMonth(picked);
  }

  /// 本月汇总横幅：渐变卡 + 本月总工时/本周/天数。
  Widget _buildBanner(ColorScheme scheme) {
    final gradient = LinearGradient(
      colors: [scheme.primary, scheme.primary.withValues(alpha: 0.75)],
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
    );
    Widget stat(String label, String value) {
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: scheme.onPrimary.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: scheme.onPrimary,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          stat('本月总工时', '${_fmtHours(monthTotal)}小时'),
          stat('本周', '${_fmtHours(weekTotal)}小时'),
          stat('本月天数', '$monthDays天'),
        ],
      ),
    );
  }

  Widget _buildCalendar(BuildContext context, ColorScheme scheme) {
    final first = DateTime(viewMonth.year, viewMonth.month, 1);
    final daysInMonth = DateTime(viewMonth.year, viewMonth.month + 1, 0).day;
    final leading = first.weekday - 1;
    final totalCells = ((leading + daysInMonth + 6) ~/ 7) * 7;
    final today = _dateOnly(DateTime.now());
    final prevMonthDays = DateTime(viewMonth.year, viewMonth.month, 0).day;
    // 格子高按气泡大小动态算：内容 = 上2 + 日期20 + 农历14 + 绿点6 +
    // 两颗气泡（2×气泡高+3）+ 下2，再留 3 空隙；宽按屏幕算。
    final cellW = (MediaQuery.of(context).size.width - 40 - 6 * 5) / 7;
    final contentH = 50 + 2 * bubbleSize;
    final aspect = (cellW / contentH).clamp(0.40, 0.62);

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        childAspectRatio: aspect,
        mainAxisSpacing: 5,
        crossAxisSpacing: 5,
      ),
      itemCount: totalCells,
      itemBuilder: (context, index) {
        final dayNum = index - leading + 1;
        if (dayNum < 1 || dayNum > daysInMonth) {
          final otherNum = dayNum < 1
              ? prevMonthDays + dayNum
              : dayNum - daysInMonth;
          return Container(
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: 5),
            decoration: BoxDecoration(
              color: scheme.surface.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(13),
              border: showCellBorder
                  ? Border.all(
                      color:
                          cellBorderColor ??
                          scheme.outlineVariant.withValues(alpha: 0.5),
                      width: cellBorderWidth,
                    )
                  : null,
            ),
            child: Text(
              '$otherNum',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant.withValues(alpha: 0.45),
                fontWeight: FontWeight.w600,
              ),
            ),
          );
        }

        final date = DateTime(viewMonth.year, viewMonth.month, dayNum);
        final key = _dateKey(date);
        final record = records[key];
        final isToday = date == today;
        final isSelected =
            selectedDay != null && _dateOnly(selectedDay!) == date;
        final isMultiSelected = multiSelect && multiSelected.contains(key);
        final isCheckedIn = checkedIn.contains(key);
        final label = _dayLabel(date);
        final income = dayIncome[key] ?? 0;

        return LayoutBuilder(
          builder: (context, constraints) {
            final radius = (bubbleRoundness / 100 * constraints.maxWidth / 2)
                .clamp(9.0, 16.0)
                .toDouble();
            // 选中/多选勾选：浅豌豆绿底 + 绿边框；今天：柔和绿底（无边框）。
            final bool isDark = scheme.brightness == Brightness.dark;
            final bool highlighted = isSelected || isMultiSelected;
            final Color background;
            if (highlighted) {
              background = isDark
                  ? const Color(0xFF1E3A26)
                  : const Color(0xFFE8F5E9);
            } else if (isToday) {
              background = isDark
                  ? const Color(0xFF2A4A33)
                  : const Color(0xFFC8E6C9);
            } else {
              background = scheme.surface;
            }

            return Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(radius),
                onTap: () => onSelectDay(date),
                child: Ink(
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(radius),
                    border: showCellBorder
                        ? Border.all(
                            color: highlighted
                                ? const Color(0xFF66BB6A)
                                : (cellBorderColor ??
                                      scheme.outlineVariant.withValues(
                                        alpha: 0.5,
                                      )),
                            width: highlighted
                                ? math.max(cellBorderWidth, 1.5)
                                : cellBorderWidth,
                          )
                        : null,
                  ),
                  child: Column(
                    children: [
                      // 日期。
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Text(
                          '$dayNum',
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                fontSize: 17,
                                height: 1.15,
                                fontWeight: highlighted || isToday
                                    ? FontWeight.w800
                                    : FontWeight.w700,
                                color: scheme.onSurface,
                              ),
                        ),
                      ),
                      // 农历/节日（小字）。
                      Text(
                        label.label,
                        style: TextStyle(
                          fontSize: 10,
                          height: 1.4,
                          color: label.isFestival
                              ? holidayColor
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                      // 选中/今天小绿点。
                      Container(
                        width: 5,
                        height: 5,
                        margin: const EdgeInsets.only(top: 3, bottom: 2),
                        decoration: BoxDecoration(
                          color: (highlighted || isToday)
                              ? const Color(0xFF66BB6A)
                              : Colors.transparent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      // 工时/收入气泡（2 个以内）。
                      Padding(
                        padding: const EdgeInsets.fromLTRB(3, 0, 3, 2),
                        child: _buildDayPills(
                          scheme,
                          record,
                          isCheckedIn,
                          income,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDayPills(
    ColorScheme scheme,
    WorkRecord? record,
    bool isCheckedIn,
    double income,
  ) {
    // 班次气泡：白班=绿底白字，夜班=黑底白字；休息=灰底灰字；
    // 加班=橙底深字；请假=紫底白字；收入模式=金额绿底白字。
    // 设了气泡颜色就全部用它做底色，设了气泡字体颜色就全部用它做字色。
    Widget chip(String s, {required Color bg, Color? fg}) {
      final bgColor = bubbleColor ?? bg;
      final fgColor = bubbleTextColor ?? fg ?? scheme.onPrimary;
      return Container(
        height: bubbleSize,
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 3),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [bgColor, bgColor.withValues(alpha: 0.82)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(bubbleShape * bubbleSize / 2),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.65),
            width: 0.7,
          ),
        ),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            s,
            maxLines: 1,
            style: TextStyle(
              fontSize: bubbleFontSize,
              height: 1,
              fontWeight: FontWeight.w700,
              color: fgColor,
            ),
          ),
        ),
      );
    }

    final shift = record?.shift ?? '';
    final List<Widget> pills = [];
    // 休息日只显示“休息”。
    if (shift == '休息') {
      pills.add(
        chip(
          '休息',
          bg: scheme.surfaceContainerHighest,
          fg: scheme.onSurfaceVariant,
        ),
      );
      return Column(mainAxisSize: MainAxisSize.min, children: pills);
    }
    // 班次（白班/夜班）。
    if (shift.isNotEmpty) {
      pills.add(
        chip(
          shift,
          bg: shift == '夜班' ? const Color(0xFF1B1B1F) : scheme.primary,
        ),
      );
    }
    // 工时。
    if (record != null && record.hours > 0) {
      pills.add(chip('${_fmtHours(record.hours)}h', bg: scheme.primary));
    }
    // 收入（收入模式且有收入时，显示金额）。
    if (displayMode == 'income' && income > 0) {
      pills.add(chip(_moneyShort(income), bg: scheme.primary));
    }
    // 加班（小时）。
    if (record != null && record.otHours > 0) {
      pills.add(
        chip(
          '加班${_fmtHours(record.otHours)}h',
          bg: const Color(0xFFF9A825),
          fg: const Color(0xFF1A1A1A),
        ),
      );
    }
    // 请假（小时）。
    if (record != null && record.leaveHours > 0) {
      pills.add(
        chip(
          '请假${_fmtHours(record.leaveHours)}h',
          bg: scheme.tertiaryContainer,
          fg: scheme.onTertiaryContainer,
        ),
      );
    }
    // 仅打卡 / 有备注：绿勾。
    if (pills.isEmpty &&
        (isCheckedIn ||
            (record != null &&
                (record.note.isNotEmpty ||
                    record.location.isNotEmpty ||
                    record.pieces > 0)))) {
      pills.add(chip('✓', bg: scheme.primary));
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < pills.length && i < 2; i++) ...[
          if (i > 0) const SizedBox(height: 3),
          pills[i],
        ],
      ],
    );
  }

  Widget _buildRecordTile(
    MapEntry<DateTime, WorkRecord> entry,
    ColorScheme scheme,
  ) {
    final date = entry.key;
    final record = entry.value;
    final String main;
    if (record.shift.isNotEmpty && record.hours > 0) {
      main = '${record.shift} · ${_fmtHours(record.hours)}小时';
    } else if (record.shift.isNotEmpty) {
      main = record.shift;
    } else if (record.hours > 0) {
      main = '${_fmtHours(record.hours)}小时';
    } else if (record.leaveHours > 0) {
      main = '请假${_fmtHours(record.leaveHours)}小时';
    } else if (record.pieces > 0) {
      main = '计件${_fmtHours(record.pieces)}件';
    } else {
      main = '已打卡';
    }
    final isLocation = record.location.isNotEmpty;
    final sub = isLocation ? record.location : record.note;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => onEditRecord(date),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${date.month}月${date.day}日',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '周${_weekdayNames[date.weekday - 1]}',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                Container(
                  width: 1,
                  height: 36,
                  margin: const EdgeInsets.symmetric(horizontal: 14),
                  color: scheme.outlineVariant.withValues(alpha: 0.4),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        main,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (sub.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              isLocation
                                  ? Icons.location_on_outlined
                                  : Icons.notes_outlined,
                              size: 14,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                sub,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: scheme.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------- 记录页 ----------
class RecordsPage extends StatelessWidget {
  const RecordsPage({
    super.key,
    required this.records,
    required this.onEdit,
    required this.onDelete,
    required this.bottomPadding,
  });

  final List<MapEntry<DateTime, WorkRecord>> records;
  final void Function(DateTime) onEdit;
  final void Function(DateTime) onDelete;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottomPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _GradientText(
            '全部记录',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '共 ${records.length} 条',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          if (records.isEmpty)
            Card(
              elevation: 0,
              color: scheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  '还没有任何记录，从首页打卡开始记',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ),
            )
          else
            ...records.map((e) {
              final d = e.key;
              final r = e.value;
              return Card(
                elevation: 0,
                color: scheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  leading: CircleAvatar(
                    backgroundColor: scheme.primaryContainer,
                    child: Text(
                      '${d.day}',
                      style: TextStyle(
                        color: scheme.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    '${d.year}年${d.month}月${d.day}日 星期${_weekdayNames[d.weekday - 1]}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: _recordDetail(r).isEmpty
                      ? null
                      : Text(_recordDetail(r)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _recordTrailing(r),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: scheme.primary,
                          fontSize: 15,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 20),
                        color: scheme.onSurfaceVariant,
                        onPressed: () => onDelete(d),
                      ),
                    ],
                  ),
                  onTap: () => onEdit(d),
                ),
              );
            }),
        ],
      ),
    );
  }
}

// ---------- 统计页：每月工时统计 ----------
class StatsPage extends StatelessWidget {
  const StatsPage({
    super.key,
    required this.records,
    required this.viewMonth,
    required this.chartType,
    required this.chartSwap,
    required this.onPrevMonth,
    required this.onNextMonth,
    required this.onGoThisMonth,
    required this.bottomPadding,
  });

  final Map<String, WorkRecord> records;
  final DateTime viewMonth;
  final String chartType;
  final bool chartSwap;
  final VoidCallback onPrevMonth;
  final VoidCallback onNextMonth;
  final VoidCallback onGoThisMonth;
  final double bottomPadding;

  double _monthTotal(DateTime month) {
    double total = 0;
    for (final entry in records.entries) {
      final parts = entry.key.split('-');
      if (parts.length == 3 &&
          int.parse(parts[0]) == month.year &&
          int.parse(parts[1]) == month.month) {
        total += entry.value.hours;
      }
    }
    return total;
  }

  List<(String, double)> _last6Months() {
    final now = DateTime.now();
    final list = <(String, double)>[];
    for (int i = 5; i >= 0; i--) {
      final m = DateTime(now.year, now.month - i, 1);
      list.add(('${m.month}月', _monthTotal(m)));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final isThisMonth =
        viewMonth.year == now.year && viewMonth.month == now.month;

    final total = _monthTotal(viewMonth);
    final daysInMonth = DateTime(viewMonth.year, viewMonth.month + 1, 0).day;
    int days = 0;
    int daysWithHours = 0;
    double maxDay = 0;
    for (int d = 1; d <= daysInMonth; d++) {
      final r = records[_dateKey(DateTime(viewMonth.year, viewMonth.month, d))];
      if (r != null) {
        days++;
        if (r.hours > 0) daysWithHours++;
        if (r.hours > maxDay) maxDay = r.hours;
      }
    }
    final avg = daysWithHours == 0 ? 0.0 : total / daysWithHours;
    final months = _last6Months();

    Widget statCard(String label, String value) {
      return Expanded(
        child: Card(
          elevation: 0,
          color: scheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            child: Column(
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottomPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _GradientText(
            '统计',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                '${viewMonth.year}年${viewMonth.month}月',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              if (!isThisMonth)
                TextButton(onPressed: onGoThisMonth, child: const Text('回到本月')),
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: onPrevMonth,
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: onNextMonth,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              statCard('本月总工时', '${_fmtHours(total)}h'),
              const SizedBox(width: 10),
              statCard('平均每天', '${_fmtHours(avg)}h'),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              statCard('最多一天', '${_fmtHours(maxDay)}h'),
              const SizedBox(width: 10),
              statCard('记录天数', '$days天'),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              const Text(
                '每月工时统计',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              Text(
                chartSwap ? 'X轴：工时 · Y轴：日期' : 'X轴：日期 · Y轴：工时',
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            color: scheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _MonthlyChart(
                data: months,
                chartType: chartType,
                swap: chartSwap,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            chartType == 'line' ? '折线图 · 最近 6 个月' : '柱状图 · 最近 6 个月',
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

// ---------- 每月图表：柱状 / 折线，可互换 X/Y ----------
class _MonthlyChart extends StatelessWidget {
  const _MonthlyChart({
    required this.data,
    required this.chartType,
    required this.swap,
  });

  final List<(String, double)> data;
  final String chartType;
  final bool swap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final maxV = data.map((e) => e.$2).fold(0.0, (a, b) => a > b ? a : b);

    if (chartType == 'line') {
      return SizedBox(
        height: 180,
        child: CustomPaint(
          painter: _LineChartPainter(
            data: data,
            swap: swap,
            lineColor: scheme.primary,
            labelColor: scheme.onSurfaceVariant,
            gridColor: scheme.outlineVariant,
          ),
          child: const SizedBox.expand(),
        ),
      );
    }

    if (!swap) {
      return SizedBox(
        height: 180,
        child: Column(
          children: [
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: data.map((e) {
                  final h = maxV == 0 ? 4.0 : 10 + (e.$2 / maxV) * 112;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (e.$2 > 0)
                            Text(
                              '${_fmtHours(e.$2)}h',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: scheme.primary,
                              ),
                            ),
                          const SizedBox(height: 4),
                          Container(
                            height: h,
                            decoration: BoxDecoration(
                              color: e.$2 == 0
                                  ? scheme.surfaceContainerHighest
                                  : scheme.primary,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: data
                  .map(
                    (e) => Expanded(
                      child: Center(
                        child: Text(
                          e.$1,
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      );
    }

    // 互换：横向柱状图，X=工时，Y=日期
    return Column(
      children: data.map((e) {
        final frac = maxV == 0 ? 0.0 : e.$2 / maxV;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              SizedBox(
                width: 36,
                child: Text(
                  e.$1,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              Expanded(
                child: Container(
                  height: 22,
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: frac == 0 ? 0.02 : frac,
                    child: Container(
                      decoration: BoxDecoration(
                        color: e.$2 == 0
                            ? scheme.surfaceContainerHighest
                            : scheme.primary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 44,
                child: Text(
                  '${_fmtHours(e.$2)}h',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: scheme.primary,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  _LineChartPainter({
    required this.data,
    required this.swap,
    required this.lineColor,
    required this.labelColor,
    required this.gridColor,
  });

  final List<(String, double)> data;
  final bool swap;
  final Color lineColor;
  final Color labelColor;
  final Color gridColor;

  void _drawText(
    Canvas canvas,
    String text,
    Offset offset,
    TextStyle style,
    TextAlign align,
  ) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout();
    final dx = align == TextAlign.center
        ? offset.dx - tp.width / 2
        : align == TextAlign.right
        ? offset.dx - tp.width
        : offset.dx;
    tp.paint(canvas, Offset(dx, offset.dy));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final maxV = data.map((e) => e.$2).fold(0.0, (a, b) => a > b ? a : b);
    final ticks = _niceTicks(maxV);
    final top = ticks.last;
    const leftPad = 40.0;
    const rightPad = 10.0;
    const topPad = 12.0;
    const bottomPad = 26.0;
    final plotW = size.width - leftPad - rightPad;
    final plotH = size.height - topPad - bottomPad;
    final n = data.length;

    final labelStyle = TextStyle(fontSize: 11, color: labelColor);
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    // 网格线 + 固定整刻度
    for (final t in ticks) {
      if (!swap) {
        final y = topPad + plotH * (1 - t / top);
        canvas.drawLine(
          Offset(leftPad, y),
          Offset(size.width - rightPad, y),
          gridPaint,
        );
        _drawText(
          canvas,
          _fmtHours(t),
          Offset(leftPad - 6, y - 6),
          labelStyle,
          TextAlign.right,
        );
      } else {
        final x = leftPad + plotW * (t / top);
        canvas.drawLine(
          Offset(x, topPad),
          Offset(x, size.height - bottomPad),
          gridPaint,
        );
        _drawText(
          canvas,
          _fmtHours(t),
          Offset(x, size.height - bottomPad + 6),
          labelStyle,
          TextAlign.center,
        );
      }
    }

    // 点位
    final points = <Offset>[];
    for (int i = 0; i < n; i++) {
      final v = data[i].$2;
      double px, py;
      if (!swap) {
        px = n == 1 ? leftPad + plotW / 2 : leftPad + plotW * i / (n - 1);
        py = topPad + plotH * (1 - v / top);
      } else {
        px = leftPad + plotW * (v / top);
        py = n == 1 ? topPad + plotH / 2 : topPad + plotH * i / (n - 1);
      }
      points.add(Offset(px, py));
    }

    // 面积填充
    final areaPath = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      areaPath.lineTo(points[i].dx, points[i].dy);
    }
    if (!swap) {
      areaPath
        ..lineTo(points.last.dx, topPad + plotH)
        ..lineTo(points.first.dx, topPad + plotH)
        ..close();
    } else {
      areaPath
        ..lineTo(leftPad, points.last.dy)
        ..lineTo(leftPad, points.first.dy)
        ..close();
    }
    canvas.drawPath(
      areaPath,
      Paint()
        ..shader = LinearGradient(
          colors: [
            lineColor.withValues(alpha: 0.25),
            lineColor.withValues(alpha: 0.02),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, topPad, size.width, plotH)),
    );

    // 折线
    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      linePath.lineTo(points[i].dx, points[i].dy);
    }
    canvas.drawPath(
      linePath,
      Paint()
        ..color = lineColor
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // 点 + 数值
    for (int i = 0; i < n; i++) {
      final p = points[i];
      canvas.drawCircle(p, 4.5, Paint()..color = lineColor);
      canvas.drawCircle(p, 2, Paint()..color = Colors.white);
      if (data[i].$2 > 0) {
        _drawText(
          canvas,
          '${_fmtHours(data[i].$2)}h',
          Offset(p.dx, math.max(p.dy - 20, 0)),
          TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: lineColor,
          ),
          TextAlign.center,
        );
      }
    }

    // 另一轴标签
    for (int i = 0; i < n; i++) {
      if (!swap) {
        final x = n == 1 ? leftPad + plotW / 2 : leftPad + plotW * i / (n - 1);
        _drawText(
          canvas,
          data[i].$1,
          Offset(x, size.height - bottomPad + 6),
          labelStyle,
          TextAlign.center,
        );
      } else {
        final y = n == 1 ? topPad + plotH / 2 : topPad + plotH * i / (n - 1);
        _drawText(
          canvas,
          data[i].$1,
          Offset(leftPad - 6, y - 6),
          labelStyle,
          TextAlign.right,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter old) =>
      old.data != data || old.swap != swap || old.lineColor != lineColor;
}

// ---------- 星星徽章：花形底 + 图标（按 Streak 设置页的样式） ----------
class _StarBadge extends StatelessWidget {
  const _StarBadge({required this.icon, required this.color, this.size = 48});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _FlowerPainter(color.withValues(alpha: 0.14)),
          ),
          Icon(icon, size: size * 0.45, color: color),
        ],
      ),
    );
  }
}

class _FlowerPainter extends CustomPainter {
  _FlowerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width / 2;
    final path = Path();
    const petals = 8;
    for (int i = 0; i <= 360; i++) {
      final a = i * math.pi / 180;
      // 胖星形：角只突出一小部分（半径变化 10%），整体圆润。
      final rr = r * (0.90 + 0.10 * math.cos(petals * a));
      final x = cx + rr * math.cos(a);
      final y = cy + rr * math.sin(a);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _FlowerPainter old) => old.color != color;
}

/// 棋盘格（透明度滑条与色块的底，用来表示透明）。
class _CheckerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const cell = 8.0;
    final light = Paint()..color = Colors.white;
    final dark = Paint()..color = const Color(0xFFCCCCCC);
    var row = 0;
    for (double y = 0; y < size.height; y += cell, row++) {
      var col = row;
      for (double x = 0; x < size.width; x += cell, col++) {
        canvas.drawRect(
          Rect.fromLTWH(x, y, cell, cell),
          col.isEven ? light : dark,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

// ---------- 设置页（从“我的”进入，带返回按钮） ----------
class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.themeLabel,
    required this.onCycleTheme,
    required this.bubbleRoundness,
    required this.onRoundnessChanged,
    required this.onRoundnessEnd,
    required this.chartType,
    required this.onChartTypeChanged,
    required this.chartSwap,
    required this.onChartSwapChanged,
    required this.lightBg,
    required this.lightAccent,
    required this.darkBg,
    required this.darkAccent,
    required this.holidayColor,
    required this.bubbleColor,
    required this.bubbleTextColor,
    required this.fontColor,
    required this.bubbleSize,
    required this.bubbleFontSize,
    required this.bubbleShape,
    required this.cellBorderColor,
    required this.cellBorderWidth,
    required this.showCellBorder,
    required this.onCellBorderWidthChanged,
    required this.onCellBorderWidthEnd,
    required this.onShowCellBorderChanged,
    required this.onBubbleSizeChanged,
    required this.onBubbleSizeEnd,
    required this.onBubbleFontSizeChanged,
    required this.onBubbleFontSizeEnd,
    required this.onBubbleShapeChanged,
    required this.onBubbleShapeEnd,
    required this.onColorChanged,
    required this.onResetColors,
    required this.fontScale,
    required this.onFontScaleChanged,
    required this.onFontScaleEnd,
    required this.barHeight,
    required this.onBarHeightChanged,
    required this.onBarHeightEnd,
    required this.barIconSize,
    required this.onBarIconSizeChanged,
    required this.onBarIconSizeEnd,
    required this.onShowDataSheet,
    required this.onBack,
    required this.bottomPadding,
  });

  final String themeLabel;
  final VoidCallback onCycleTheme;
  final double bubbleRoundness;
  final void Function(double) onRoundnessChanged;
  final void Function(double) onRoundnessEnd;
  final String chartType;
  final void Function(String) onChartTypeChanged;
  final bool chartSwap;
  final void Function(bool) onChartSwapChanged;
  final Color lightBg;
  final Color lightAccent;
  final Color darkBg;
  final Color darkAccent;
  final Color holidayColor;
  final Color? bubbleColor;
  final Color? bubbleTextColor;
  final Color? fontColor;
  final double bubbleSize;
  final double bubbleFontSize;
  final double bubbleShape;
  final Color? cellBorderColor;
  final double cellBorderWidth;
  final bool showCellBorder;
  final void Function(double) onCellBorderWidthChanged;
  final VoidCallback onCellBorderWidthEnd;
  final void Function(bool) onShowCellBorderChanged;
  final void Function(double) onBubbleSizeChanged;
  final VoidCallback onBubbleSizeEnd;
  final void Function(double) onBubbleFontSizeChanged;
  final VoidCallback onBubbleFontSizeEnd;
  final void Function(double) onBubbleShapeChanged;
  final VoidCallback onBubbleShapeEnd;
  final void Function(String which, Color? color) onColorChanged;
  final VoidCallback onResetColors;
  final double fontScale;
  final void Function(double) onFontScaleChanged;
  final VoidCallback onFontScaleEnd;
  final double barHeight;
  final void Function(double) onBarHeightChanged;
  final VoidCallback onBarHeightEnd;
  final double barIconSize;
  final void Function(double) onBarIconSizeChanged;
  final VoidCallback onBarIconSizeEnd;
  final VoidCallback onShowDataSheet;
  final VoidCallback onBack;
  final double bottomPadding;

  Widget _rowCard({
    required ColorScheme scheme,
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return Card(
      elevation: 0,
      color: scheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: _StarBadge(icon: icon, color: scheme.primary),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        subtitle: subtitle == null ? null : Text(subtitle),
        trailing: trailing,
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottomPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: onBack,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Icon(Icons.arrow_back, color: scheme.onSurface),
                ),
              ),
              const SizedBox(width: 12),
              const _GradientText(
                '设置',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _rowCard(
            scheme: scheme,
            icon: Icons.palette_outlined,
            title: '外观',
            subtitle: '浅色白绿 / 深色黑红',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  themeLabel,
                  style: TextStyle(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
              ],
            ),
            onTap: onCycleTheme,
          ),
          _rowCard(
            scheme: scheme,
            icon: Icons.storage,
            title: '数据管理',
            subtitle: '导出备份、导入备份与清理',
            trailing: Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
            onTap: onShowDataSheet,
          ),
          _bubbleCard(context, scheme),
          const SizedBox(height: 12),
          _chartCard(context, scheme),
          const SizedBox(height: 12),
          _colorCard(context, scheme),
          const SizedBox(height: 12),
          _sizeCard(context, scheme),
        ],
      ),
    );
  }

  Widget _bubbleCard(BuildContext context, ColorScheme scheme) {
    final radius = bubbleRoundness / 100 * 28;
    return Card(
      elevation: 0,
      color: scheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _StarBadge(
                  icon: Icons.dashboard_customize_outlined,
                  color: scheme.primary,
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '日期气泡',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text('拖动滑条，从方形变到圆形', style: TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: BorderRadius.circular(radius),
                  ),
                  child: Center(
                    child: Text(
                      '28',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: scheme.onPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Slider(
              value: bubbleRoundness,
              min: 0,
              max: 100,
              divisions: 20,
              label: '${bubbleRoundness.round()}%',
              onChanged: onRoundnessChanged,
              onChangeEnd: onRoundnessEnd,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('方形', style: TextStyle(color: scheme.onSurfaceVariant)),
                Text('圆形', style: TextStyle(color: scheme.onSurfaceVariant)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _chartCard(BuildContext context, ColorScheme scheme) {
    return Card(
      elevation: 0,
      color: scheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _StarBadge(
                  icon: Icons.show_chart_outlined,
                  color: scheme.primary,
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '统计图表',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text('每月工时统计的图表样式', style: TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment<String>(
                  value: 'bar',
                  label: Text('柱状图'),
                  icon: Icon(Icons.bar_chart),
                ),
                ButtonSegment<String>(
                  value: 'line',
                  label: Text('折线图'),
                  icon: Icon(Icons.show_chart),
                ),
              ],
              selected: <String>{chartType},
              onSelectionChanged: (s) => onChartTypeChanged(s.first),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('互换 X / Y 轴'),
              subtitle: Text(chartSwap ? 'X轴：工时 · Y轴：日期' : 'X轴：日期 · Y轴：工时'),
              value: chartSwap,
              onChanged: onChartSwapChanged,
              thumbIcon: WidgetStateProperty.resolveWith<Icon?>(
                (states) => states.contains(WidgetState.selected)
                    ? Icon(Icons.check, size: 16, color: scheme.primary)
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _colorCard(BuildContext context, ColorScheme scheme) {
    Widget colorRow({
      required String label,
      required Color value,
      required List<Color> presets,
      required String which,
      required String title,
      required Color defaultColor,
    }) {
      return InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openColorPicker(
          context: context,
          title: title,
          current: value,
          presets: presets,
          defaultColor: defaultColor,
          onPicked: (c) => onColorChanged(which, c),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: value,
                  shape: BoxShape.circle,
                  border: Border.all(color: scheme.outlineVariant),
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right,
                size: 18,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      );
    }

    // 可空颜色行：没设时显示“跟随”，点开调色盘；盘里有“跟随”按钮可清掉。
    // fallback 是没设时调色盘打开的初始颜色（气泡用主色，字体用当前主文字色）。
    Widget colorRowNullable({
      required String label,
      required Color? value,
      required Color fallback,
      required List<Color> presets,
      required String which,
      required String title,
    }) {
      return InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openColorPicker(
          context: context,
          title: title,
          current: value ?? fallback,
          presets: presets,
          allowFollow: true,
          onFollow: () => onColorChanged(which, null),
          onPicked: (c) => onColorChanged(which, c),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              if (value == null)
                Text(
                  '跟随',
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                )
              else
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: value,
                    shape: BoxShape.circle,
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                ),
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right,
                size: 18,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      );
    }

    // 日历气泡大小滑条。
    Widget sizeRow({
      required String label,
      required String valueLabel,
      required double value,
      required double min,
      required double max,
      required int divisions,
      required void Function(double) onChanged,
      required VoidCallback onChangeEnd,
    }) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                valueLabel,
                style: TextStyle(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
            onChangeEnd: (_) => onChangeEnd(),
          ),
        ],
      );
    }

    return Card(
      elevation: 0,
      color: scheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _StarBadge(
                  icon: Icons.color_lens_outlined,
                  color: scheme.primary,
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '界面颜色',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text('白天与黑夜分开设置，点色块调颜色', style: TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text('白天', style: TextStyle(fontWeight: FontWeight.w800)),
            colorRow(
              label: '背景色',
              value: lightBg,
              presets: _lightBgPresets,
              which: 'light_bg',
              title: '白天 · 背景色',
              defaultColor: _defaultLightBg,
            ),
            colorRow(
              label: '强调色',
              value: lightAccent,
              presets: _accentPresets,
              which: 'light_accent',
              title: '白天 · 强调色',
              defaultColor: _defaultLightAccent,
            ),
            Divider(color: scheme.outlineVariant),
            const Text('黑夜', style: TextStyle(fontWeight: FontWeight.w800)),
            colorRow(
              label: '背景色',
              value: darkBg,
              presets: _darkBgPresets,
              which: 'dark_bg',
              title: '黑夜 · 背景色',
              defaultColor: _defaultDarkBg,
            ),
            colorRow(
              label: '强调色',
              value: darkAccent,
              presets: _accentPresets,
              which: 'dark_accent',
              title: '黑夜 · 强调色',
              defaultColor: _defaultDarkAccent,
            ),
            Divider(color: scheme.outlineVariant),
            const Text('日历', style: TextStyle(fontWeight: FontWeight.w800)),
            colorRow(
              label: '节假日文字',
              value: holidayColor,
              presets: _holidayPresets,
              which: 'holiday',
              title: '节假日 · 文字颜色',
              defaultColor: _defaultHolidayColor,
            ),
            colorRowNullable(
              label: '气泡颜色',
              value: bubbleColor,
              fallback: scheme.primary,
              presets: _accentPresets,
              which: 'bubble',
              title: '气泡 · 颜色',
            ),
            colorRowNullable(
              label: '气泡字体颜色',
              value: bubbleTextColor,
              fallback: scheme.onPrimary,
              presets: _accentPresets,
              which: 'bubble_text',
              title: '气泡 · 字体颜色',
            ),
            sizeRow(
              label: '气泡大小',
              valueLabel: '${bubbleSize.round()}',
              value: bubbleSize,
              min: 12,
              max: 20,
              divisions: 8,
              onChanged: onBubbleSizeChanged,
              onChangeEnd: onBubbleSizeEnd,
            ),
            sizeRow(
              label: '气泡字体大小',
              valueLabel: '${bubbleFontSize.round()}',
              value: bubbleFontSize,
              min: 8,
              max: 14,
              divisions: 6,
              onChanged: onBubbleFontSizeChanged,
              onChangeEnd: onBubbleFontSizeEnd,
            ),
            sizeRow(
              label: '气泡形状',
              valueLabel: bubbleShape <= 0
                  ? '长方形'
                  : bubbleShape >= 1
                  ? '圆形'
                  : '${(bubbleShape * 100).round()}%',
              value: bubbleShape,
              min: 0,
              max: 1,
              divisions: 10,
              onChanged: onBubbleShapeChanged,
              onChangeEnd: onBubbleShapeEnd,
            ),
            colorRowNullable(
              label: '格子描边颜色',
              value: cellBorderColor,
              fallback: scheme.outlineVariant,
              presets: _accentPresets,
              which: 'cell_border',
              title: '格子 · 描边颜色',
            ),
            sizeRow(
              label: '格子描边粗细',
              valueLabel: cellBorderWidth.toStringAsFixed(1),
              value: cellBorderWidth,
              min: 0.5,
              max: 3,
              divisions: 5,
              onChanged: onCellBorderWidthChanged,
              onChangeEnd: onCellBorderWidthEnd,
            ),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    '显示格子描边',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
                Switch(
                  value: showCellBorder,
                  onChanged: onShowCellBorderChanged,
                ),
              ],
            ),
            Divider(color: scheme.outlineVariant),
            colorRowNullable(
              label: 'App字体主颜色',
              value: fontColor,
              fallback: scheme.onSurface,
              presets: _accentPresets,
              which: 'font',
              title: 'App 字体 · 主颜色',
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onResetColors,
                child: const Text('恢复默认颜色'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sizeCard(BuildContext context, ColorScheme scheme) {
    Widget sliderRow({
      required String label,
      required String valueLabel,
      required double value,
      required double min,
      required double max,
      required int divisions,
      required void Function(double) onChanged,
      required void Function(double) onChangeEnd,
    }) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                valueLabel,
                style: TextStyle(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
            onChangeEnd: onChangeEnd,
          ),
        ],
      );
    }

    return Card(
      elevation: 0,
      color: scheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _StarBadge(
                  icon: Icons.format_size_outlined,
                  color: scheme.primary,
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '显示大小',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text('字体与底栏的尺寸', style: TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            sliderRow(
              label: '字体大小',
              valueLabel: '${(fontScale * 100).round()}%',
              value: fontScale,
              min: 0.8,
              max: 1.3,
              divisions: 10,
              onChanged: onFontScaleChanged,
              onChangeEnd: (_) => onFontScaleEnd(),
            ),
            sliderRow(
              label: '底栏高度',
              valueLabel: '${barHeight.round()}',
              value: barHeight,
              min: 52,
              max: 76,
              divisions: 12,
              onChanged: onBarHeightChanged,
              onChangeEnd: (_) => onBarHeightEnd(),
            ),
            sliderRow(
              label: '底栏图标',
              valueLabel: '${barIconSize.round()}',
              value: barIconSize,
              min: 18,
              max: 28,
              divisions: 10,
              onChanged: onBarIconSizeChanged,
              onChangeEnd: (_) => onBarIconSizeEnd(),
            ),
          ],
        ),
      ),
    );
  }

  /// 打开调色盘二级页面（aurora_palette）。参数与旧 _pickColor 相同，
  /// 只是不再弹对话框：点保存回传颜色，点跟随回传 null（可空颜色），
  /// 点恢复默认回传 defaultColor，点返回不改。
  void _openColorPicker({
    required BuildContext context,
    required String title,
    required Color current,
    required List<Color> presets,
    Color? defaultColor,
    bool allowFollow = false,
    VoidCallback? onFollow,
    required void Function(Color) onPicked,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => ColorPickerPage(
          title: title,
          initial: current,
          presets: presets,
          defaultColor: defaultColor,
          allowFollow: allowFollow,
          onFollow: onFollow,
          onPicked: onPicked,
        ),
      ),
    );
  }
}

// ---------- 调色盘二级页面（aurora_palette） ----------
// 全 App 的调色盘入口都推这个页面，不再弹对话框。
// HEX 支持 #RGB、#RRGGBB、#AARRGGBB 三种写法；RGB 用自己的三个输入框
// （aurora 自带的 RGB 字色在浅色模式下看不清，已隐藏）。
// HEX 框可以自由改、自由删到只剩 #：输入时不改写、不报错；错了只
// 禁掉“保存”（离焦时再在框下提示），改对了就恢复。
class ColorPickerPage extends StatefulWidget {
  const ColorPickerPage({
    super.key,
    required this.title,
    required this.initial,
    required this.presets,
    this.defaultColor,
    this.allowFollow = false,
    this.onFollow,
    required this.onPicked,
  });

  final String title;
  final Color initial;
  final List<Color> presets;
  final Color? defaultColor;
  final bool allowFollow;
  final VoidCallback? onFollow;
  final void Function(Color) onPicked;

  @override
  State<ColorPickerPage> createState() => _ColorPickerPageState();
}

class _ColorPickerPageState extends State<ColorPickerPage> {
  late final CosmicColorController _controller;
  late final TextEditingController _hexController;
  late final TextEditingController _rCtrl;
  late final TextEditingController _gCtrl;
  late final TextEditingController _bCtrl;
  final _hexFocus = FocusNode();
  final _rFocus = FocusNode();
  final _gFocus = FocusNode();
  final _bFocus = FocusNode();
  String? _hexError;

  @override
  void initState() {
    super.initState();
    _controller = CosmicColorController(initialColor: widget.initial);
    _hexController = TextEditingController(text: _hexOf(widget.initial));
    _rCtrl = TextEditingController(
      text: (widget.initial.r * 255.0).round().toString(),
    );
    _gCtrl = TextEditingController(
      text: (widget.initial.g * 255.0).round().toString(),
    );
    _bCtrl = TextEditingController(
      text: (widget.initial.b * 255.0).round().toString(),
    );
    _controller.addListener(_onControllerChanged);
    _hexFocus.addListener(_onHexFocusChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _hexFocus.removeListener(_onHexFocusChanged);
    _controller.dispose();
    _hexController.dispose();
    _rCtrl.dispose();
    _gCtrl.dispose();
    _bCtrl.dispose();
    _hexFocus.dispose();
    _rFocus.dispose();
    _gFocus.dispose();
    _bFocus.dispose();
    super.dispose();
  }

  String _hexOf(Color c) =>
      '#${c.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';

  // HEX：#RGB、#RRGGBB、#AARRGGBB 三种都接受（8 位是 ARGB）。
  Color? _parseHex(String s) {
    final h = s.trim().replaceAll('#', '').replaceAll(' ', '');
    if (RegExp(r'^[0-9a-fA-F]{3}$').hasMatch(h)) {
      final r = h[0] + h[0];
      final g = h[1] + h[1];
      final b = h[2] + h[2];
      return Color(int.parse('FF$r$g$b', radix: 16));
    }
    if (RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(h)) {
      return Color(int.parse('FF$h', radix: 16));
    }
    if (RegExp(r'^[0-9a-fA-F]{8}$').hasMatch(h)) {
      return Color(int.parse(h, radix: 16));
    }
    return null;
  }

  // HEX 框里的内容算不算错：去掉 # 后为空（没填、只剩 #）不算错，
  // 有字但拼不成颜色才算错；错了就禁保存。
  bool get _hexInvalid {
    final h = _hexController.text
        .trim()
        .replaceAll('#', '')
        .replaceAll(' ', '');
    if (h.isEmpty) return false;
    return _parseHex(_hexController.text) == null;
  }

  bool get _anyInputFocused =>
      _hexFocus.hasFocus ||
      _rFocus.hasFocus ||
      _gFocus.hasFocus ||
      _bFocus.hasFocus;

  // 拾色器里拖动改了颜色，就把 HEX 与 RGB 框同步成新值；
  // 用户正在框里打字时不动，避免改写用户正在输的内容。
  void _onControllerChanged() {
    if (_anyInputFocused) return;
    final c = _controller.color;
    final hex = _hexOf(c);
    setState(() {
      if (_hexController.text != hex) _hexController.text = hex;
      _hexError = null;
      _rCtrl.text = (c.r * 255.0).round().toString();
      _gCtrl.text = (c.g * 255.0).round().toString();
      _bCtrl.text = (c.b * 255.0).round().toString();
    });
  }

  // 离焦时再校验 HEX：错了在框下提示；空了（只剩 #）就恢复成当前颜色。
  void _onHexFocusChanged() {
    if (_hexFocus.hasFocus) return;
    final text = _hexController.text.trim();
    if (text.isEmpty || text == '#') {
      setState(() {
        _hexController.text = _hexOf(_controller.color);
        _hexError = null;
      });
      return;
    }
    setState(() {
      _hexError = _parseHex(text) == null ? '格式不对，用 #RRGGBB' : null;
    });
  }

  // RGB 三格都填了合法数字（0–255）时，把颜色同步到拾色器。
  void _applyRgb() {
    final r = int.tryParse(_rCtrl.text.trim());
    final g = int.tryParse(_gCtrl.text.trim());
    final b = int.tryParse(_bCtrl.text.trim());
    if (r == null || g == null || b == null) return;
    if (r < 0 || r > 255 || g < 0 || g > 255 || b < 0 || b > 255) return;
    _controller.updateColor(
      Color.fromARGB((_controller.alpha * 255).round(), r, g, b),
    );
  }

  void _save() {
    if (_hexInvalid) return;
    widget.onPicked(_controller.color);
    Navigator.of(context).pop();
  }

  void _follow() {
    widget.onFollow?.call();
    Navigator.of(context).pop();
  }

  void _resetDefault() {
    final d = widget.defaultColor;
    if (d == null) return;
    widget.onPicked(d);
    Navigator.of(context).pop();
  }

  Widget _swatch(Color c, String label, ColorScheme scheme) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 44,
            width: double.infinity,
            child: Stack(
              children: [
                Positioned.fill(child: CustomPaint(painter: _CheckerPainter())),
                Positioned.fill(child: Container(color: c)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _rgbField({
    required String label,
    required Color labelColor,
    required TextEditingController controller,
    required FocusNode focusNode,
  }) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: labelColor,
            ),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: controller,
            focusNode: focusNode,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            ),
            onChanged: (_) => _applyRgb(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title), centerTitle: false),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 当前 vs 新颜色。
            Row(
              children: [
                Expanded(child: _swatch(widget.initial, '当前', scheme)),
                const SizedBox(width: 12),
                Expanded(child: _swatch(_controller.color, '新颜色', scheme)),
              ],
            ),
            const SizedBox(height: 16),
            CosmicColorPicker(
              controller: _controller,
              showHex: false,
              showRgb: false,
              showAlpha: true,
              showRecentColors: false,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _rgbField(
                  label: 'R',
                  labelColor: Colors.red,
                  controller: _rCtrl,
                  focusNode: _rFocus,
                ),
                const SizedBox(width: 10),
                _rgbField(
                  label: 'G',
                  labelColor: Colors.green,
                  controller: _gCtrl,
                  focusNode: _gFocus,
                ),
                const SizedBox(width: 10),
                _rgbField(
                  label: 'B',
                  labelColor: Colors.blue,
                  controller: _bCtrl,
                  focusNode: _bFocus,
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _hexController,
              focusNode: _hexFocus,
              decoration: InputDecoration(
                labelText: 'HEX 值（#RRGGBB）',
                hintText: '#22C55E，可填 #RGB、#RRGGBB、#AARRGGBB',
                border: const OutlineInputBorder(),
                errorText: _hexError,
              ),
              onChanged: (v) {
                final c = _parseHex(v);
                setState(() {
                  if (c != null) {
                    _hexError = null;
                    _controller.updateColor(c);
                  }
                });
              },
            ),
            const SizedBox(height: 16),
            const Text('预设颜色'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: widget.presets.map((c) {
                final isSel = c.toARGB32() == _controller.color.toARGB32();
                return InkWell(
                  onTap: () => _controller.updateColor(c),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSel ? scheme.primary : scheme.outlineVariant,
                        width: isSel ? 3 : 1,
                      ),
                    ),
                    child: isSel
                        ? Icon(Icons.check, color: _bestOnColor(c), size: 20)
                        : null,
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Row(
            children: [
              if (widget.allowFollow)
                TextButton(onPressed: _follow, child: const Text('跟随')),
              if (widget.defaultColor != null)
                TextButton(onPressed: _resetDefault, child: const Text('恢复默认')),
              const Spacer(),
              FilledButton(
                onPressed: _hexInvalid ? null : _save,
                child: const Text('保存'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------- 记工时表单 ----------
/// 记工时二级页面：点日历上的日期推入，内容与原来底部弹窗的表单一致。
/// 记工时页输入校验失败时抛的内部异常（只用来中断保存，不显示）。
class _InvalidInput implements Exception {}

class RecordEditorPage extends StatefulWidget {
  const RecordEditorPage({
    super.key,
    required this.date,
    required this.initial,
    required this.showShift,
    required this.showLocation,
    required this.onShowShiftChanged,
    required this.onShowLocationChanged,
    required this.onSave,
    required this.onDelete,
  });

  final DateTime date;
  final WorkRecord? initial;
  final bool showShift;
  final bool showLocation;
  // 记录弹窗控制开关（原在方案页，现移到本页内）：切了立刻生效并存回设置。
  final ValueChanged<bool> onShowShiftChanged;
  final ValueChanged<bool> onShowLocationChanged;
  final void Function(WorkRecord record) onSave;
  final VoidCallback? onDelete;

  @override
  State<RecordEditorPage> createState() => _RecordEditorPageState();
}

class _RecordEditorPageState extends State<RecordEditorPage> {
  late final TextEditingController _hoursController;
  late final TextEditingController _noteController;
  late final TextEditingController _leaveController;
  late final TextEditingController _locationController;
  late final TextEditingController _customShiftController;
  late final TextEditingController _piecesController;
  late final TextEditingController _pieceRateController;
  late final TextEditingController _otController;
  late final TextEditingController _dayDeductionController;
  late final TextEditingController _daySubsidyController;
  late bool _compLeave;
  // 班次：''=无，'白班'，'夜班'，'其他'（自定义名）。
  late String _shift;
  // 记录弹窗控制的本地开关（初值取传入的设置，切了本页立刻生效）。
  late bool _showShift;
  late bool _showLocation;

  @override
  void initState() {
    super.initState();
    _showShift = widget.showShift;
    _showLocation = widget.showLocation;
    final init = widget.initial;
    _hoursController = TextEditingController(
      text: init == null || init.hours == 0 ? '' : _fmtHours(init.hours),
    );
    _noteController = TextEditingController(text: init?.note ?? '');
    _leaveController = TextEditingController(
      text: init == null || init.leaveHours == 0
          ? ''
          : _fmtHours(init.leaveHours),
    );
    _locationController = TextEditingController(text: init?.location ?? '');
    _piecesController = TextEditingController(
      text: init == null || init.pieces == 0 ? '' : _fmtHours(init.pieces),
    );
    _pieceRateController = TextEditingController(
      text: init == null || init.pieceRate == 0
          ? ''
          : init.pieceRate.toString(),
    );
    _otController = TextEditingController(
      text: init == null || init.otHours == 0 ? '' : _fmtHours(init.otHours),
    );
    _dayDeductionController = TextEditingController(
      text: init == null || init.dayDeduction == 0
          ? ''
          : _fmtHours(init.dayDeduction),
    );
    _daySubsidyController = TextEditingController(
      text: init == null || init.daySubsidy == 0
          ? ''
          : _fmtHours(init.daySubsidy),
    );
    _compLeave = init?.compLeave ?? false;
    final s = init?.shift ?? '';
    if (s == '白班' || s == '夜班') {
      _shift = s;
      _customShiftController = TextEditingController();
    } else if (s.isEmpty) {
      _shift = '';
      _customShiftController = TextEditingController();
    } else {
      _shift = '其他';
      _customShiftController = TextEditingController(text: s);
    }
  }

  @override
  void dispose() {
    _hoursController.dispose();
    _noteController.dispose();
    _leaveController.dispose();
    _locationController.dispose();
    _customShiftController.dispose();
    _piecesController.dispose();
    _pieceRateController.dispose();
    _otController.dispose();
    _dayDeductionController.dispose();
    _daySubsidyController.dispose();
    super.dispose();
  }

  String get _effectiveShift {
    if (_shift == '其他') return _customShiftController.text.trim();
    return _shift;
  }

  void _save() {
    final hoursText = _hoursController.text.trim();
    final hours = hoursText.isEmpty ? 0.0 : double.tryParse(hoursText);
    if (hours == null || hours < 0 || hours > 24) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('请输入 0–24 之间的小时数')));
      return;
    }
    final leaveText = _leaveController.text.trim();
    final leave = leaveText.isEmpty ? 0.0 : double.tryParse(leaveText);
    if (leave == null || leave < 0 || leave > 24) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('请假请输入 0–24 之间的小时数')));
      return;
    }
    final shift = _showShift ? _effectiveShift : (widget.initial?.shift ?? '');
    final location = _showLocation
        ? _locationController.text.trim()
        : (widget.initial?.location ?? '');
    final note = _noteController.text.trim();
    final piecesText = _piecesController.text.trim();
    final pieces = piecesText.isEmpty ? 0.0 : double.tryParse(piecesText);
    if (pieces == null || pieces < 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('计件数量请输入大于等于 0 的数字')));
      return;
    }
    final pieceRateText = _pieceRateController.text.trim();
    final pieceRate = pieceRateText.isEmpty
        ? 0.0
        : double.tryParse(pieceRateText);
    if (pieceRate == null || pieceRate < 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('计件单价请输入大于等于 0 的数字')));
      return;
    }
    double parseNum(TextEditingController c, String err) {
      final t = c.text.trim();
      if (t.isEmpty) return 0;
      final v = double.tryParse(t);
      if (v == null || v < 0) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(err)));
        throw _InvalidInput();
      }
      return v;
    }

    late final double otHours;
    late final double dayDeduction;
    late final double daySubsidy;
    try {
      otHours = parseNum(_otController, '加班请输入 0–24 之间的小时数');
      if (otHours > 24) throw _InvalidInput();
      dayDeduction = parseNum(_dayDeductionController, '扣费请输入大于等于 0 的数字');
      daySubsidy = parseNum(_daySubsidyController, '补贴请输入大于等于 0 的数字');
    } on _InvalidInput {
      return;
    }
    if (hours == 0 &&
        shift.isEmpty &&
        leave == 0 &&
        location.isEmpty &&
        note.isEmpty &&
        pieces == 0 &&
        otHours == 0 &&
        !_compLeave &&
        dayDeduction == 0 &&
        daySubsidy == 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('没有要保存的内容')));
      return;
    }
    widget.onSave(
      WorkRecord(
        hours: hours,
        note: note,
        shift: shift,
        leaveHours: leave,
        location: location,
        pieces: pieces,
        pieceRate: pieceRate,
        otHours: otHours,
        compLeave: _compLeave,
        dayDeduction: dayDeduction,
        daySubsidy: daySubsidy,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.date;
    final scheme = Theme.of(context).colorScheme;
    const chips = [2.0, 4.0, 6.0, 8.0, 10.0, 12.0];
    const shiftOptions = ['', '白班', '夜班', '其他', '休息'];
    String shiftLabel(String s) => s.isEmpty ? '无班次' : s;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${d.year}年${d.month}月${d.day}日 星期${_weekdayNames[d.weekday - 1]}',
        ),
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _hoursController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: '工时（小时）',
                hintText: '例如 8 或 8.5',
                border: OutlineInputBorder(),
                suffixText: '小时',
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: chips
                  .map(
                    (c) => ActionChip(
                      label: Text('${_fmtHours(c)}小时'),
                      onPressed: () {
                        _hoursController.text = _fmtHours(c);
                      },
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _leaveController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: '请假（小时，可选）',
                hintText: '例如 8，填 0 或留空表示不请假',
                border: OutlineInputBorder(),
                suffixText: '小时',
              ),
            ),
            if (_showShift) ...[
              const SizedBox(height: 16),
              const Text(
                '班次',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: shiftOptions
                    .map(
                      (s) => ChoiceChip(
                        label: Text(shiftLabel(s)),
                        selected: _shift == s,
                        onSelected: (_) => setState(() => _shift = s),
                      ),
                    )
                    .toList(),
              ),
              if (_shift == '其他') ...[
                const SizedBox(height: 8),
                TextField(
                  controller: _customShiftController,
                  decoration: const InputDecoration(
                    labelText: '自定义班次名',
                    hintText: '例如：中班、晚班',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ],
            if (_showLocation) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _locationController,
                decoration: const InputDecoration(
                  labelText: '地点（可选）',
                  hintText: '例如：工厂、办公室',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _piecesController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: '计件数量（可选）',
                      hintText: '例如 100',
                      border: OutlineInputBorder(),
                      suffixText: '件',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _pieceRateController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: '计件单价（可选）',
                      hintText: '例如 2.5',
                      border: OutlineInputBorder(),
                      suffixText: '元/件',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _otController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: '加班（小时，可选）',
                      hintText: '例如 2',
                      helperText: '另外算，不用算进上面的工时里',
                      border: OutlineInputBorder(),
                      suffixText: '小时',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _dayDeductionController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: '扣费（元，可选）',
                      hintText: '例如 50',
                      border: OutlineInputBorder(),
                      suffixText: '元',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _daySubsidyController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: '补贴（元，可选）',
                      hintText: '例如 30',
                      border: OutlineInputBorder(),
                      suffixText: '元',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          '调休',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Switch(
                        value: _compLeave,
                        onChanged: (v) => setState(() => _compLeave = v),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(
                labelText: '备注（可选）',
                hintText: '例如：加班、项目名',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              '记录弹窗控制',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          '显示班次',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Switch(
                        value: _showShift,
                        onChanged: (v) {
                          setState(() => _showShift = v);
                          widget.onShowShiftChanged(v);
                        },
                      ),
                    ],
                  ),
                  Divider(color: scheme.outlineVariant),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          '显示地点',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Switch(
                        value: _showLocation,
                        onChanged: (v) {
                          setState(() => _showLocation = v);
                          widget.onShowLocationChanged(v);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Row(
            children: [
              if (widget.onDelete != null) ...[
                TextButton.icon(
                  onPressed: () {
                    widget.onDelete!();
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('删除'),
                  style: TextButton.styleFrom(foregroundColor: scheme.error),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: FilledButton(onPressed: _save, child: const Text('保存')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
