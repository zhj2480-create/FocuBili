import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'focus_design.dart';
import 'focus_palette.dart';

export 'focus_palette.dart';

/// 集中保存应用主题，避免每个页面重复定义颜色和控件样式。
///
/// 桌面端只改三件事：底色从纯白改为冷灰画布、层级用 1px 描边而非阴影、
/// 粉色只作为「B 站内容」的标识色。其余槽位仍由 Material 3 派生，
/// 保证原有页面（专注计时、设置、学习清单）不需要逐个改色。
abstract final class AppTheme {
  /// 品牌默认强调色：Focus Cyan-Blue `RGB(0,174,236)`。
  ///
  /// 粉色不再作为默认强调色，只保留给「这是 B 站内容」的标识
  /// （UP 徽标、未读角标、品牌字标）。
  static const Color _defaultAccent = FocusColors.cyanBlue;

  /// 国庆红的持久化色值，与设置页色块使用同一个常量。
  static const int nationalDayRedValue = 0xFFCE2D35;

  /// 国庆红的原始主题色，同时用于识别首页的节日装饰。
  static const Color nationalDayRed = Color(nationalDayRedValue);

  /// 返回指定明暗下的页面底色，供主题切换的圆形扩散铺色使用。
  static Color canvasFor({
    required Brightness brightness,
    Color seedColor = _defaultAccent,
    FocusScheme scheme = FocusScheme.fallback,
  }) {
    return FocusPalette.resolve(
      scheme: scheme,
      brightness: brightness,
      accent: seedColor,
    ).canvas;
  }

  /// 根据页面明暗背景返回可读的 Android 状态栏与导航栏图标颜色。
  static SystemUiOverlayStyle systemOverlayStyle(Brightness brightness) {
    final bool isLight = brightness == Brightness.light;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isLight ? Brightness.dark : Brightness.light,
      statusBarBrightness: isLight ? Brightness.light : Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: isLight
          ? Brightness.dark
          : Brightness.light,
    );
  }

  /// 创建跟随品牌靛蓝的浅色主题。
  ///
  /// [fontFamily] 为空时使用系统字体；设置页切到 MiSans 后整棵界面换字。
  static ThemeData light({
    Color seedColor = _defaultAccent,
    FocusScheme scheme = FocusScheme.fallback,
    String? fontFamily,
  }) {
    return _buildTheme(Brightness.light, seedColor, scheme, fontFamily);
  }

  /// 创建适合夜间观看的深色主题。
  static ThemeData dark({
    Color seedColor = _defaultAccent,
    FocusScheme scheme = FocusScheme.fallback,
    String? fontFamily,
  }) {
    return _buildTheme(Brightness.dark, seedColor, scheme, fontFamily);
  }

  /// 把 Material 派生出来的色板向设计令牌收拢。
  ///
  /// 中性槽位全部取自配色方案，`primary` 用方案骨架算出的强调色，
  /// 这样 Material 控件和 FocusKit 组件共用同一个强调色。
  static ColorScheme _scheme(
    Brightness brightness,
    Color seedColor,
    FocusPalette palette,
  ) {
    final bool isLight = brightness == Brightness.light;
    ColorScheme colors = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
      dynamicSchemeVariant: seedColor == _defaultAccent
          ? DynamicSchemeVariant.tonalSpot
          : DynamicSchemeVariant.fidelity,
    );

    colors = colors.copyWith(
      primary: palette.accent,
      onPrimary: palette.accent.computeLuminance() > 0.179
          ? Colors.black
          : Colors.white,
      surface: palette.surface,
      surfaceContainerLowest: palette.surface,
      surfaceContainerLow: palette.surface2,
      surfaceContainer: palette.surface2,
      surfaceContainerHigh: palette.surface3,
      surfaceContainerHighest: palette.surface3,
      outline: palette.borderStrong,
      outlineVariant: palette.border,
      onSurface: palette.ink1,
      onSurfaceVariant: palette.ink2,
    );

    if (!isLight) {
      colors = colors.copyWith(
        surface: palette.canvas,
        surfaceContainerLowest: palette.canvas,
        surfaceContainerLow: palette.surface,
        surfaceContainer: palette.surface,
        surfaceContainerHigh: palette.surface3,
        surfaceContainerHighest: palette.surface3,
      );
    }
    return colors;
  }

  /// 根据明暗模式生成共享的圆角、颜色和导航栏样式。
  static ThemeData _buildTheme(
    Brightness brightness,
    Color seedColor,
    FocusScheme scheme,
    String? fontFamily,
  ) {
    final bool isLight = brightness == Brightness.light;
    final FocusPalette palette = FocusPalette.resolve(
      scheme: scheme,
      brightness: brightness,
      accent: seedColor,
    );
    final ColorScheme colors = _scheme(brightness, seedColor, palette);
    final TextTheme text = _textTheme(colors, fontFamily);
    // 组件主题里的 `textStyle` 会直接成为控件内部的 DefaultTextStyle，
    // 不再经过 TextTheme 继承；这里必须逐个补上字族，否则换了 MiSans
    // 之后按钮、输入框标签仍是系统默认字体（测试环境里表现为方块）。
    TextStyle font(TextStyle style) =>
        fontFamily == null ? style : style.copyWith(fontFamily: fontFamily);

    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      textTheme: text,
      // 组件内部直接取 `Theme.of(context).textTheme.*` 时同样能拿到自定义字体。
      fontFamily: fontFamily,
      extensions: <ThemeExtension<dynamic>>[
        AppThemeAccent(seedColor: seedColor),
        palette,
      ],
      scaffoldBackgroundColor: palette.canvas,
      // 标题栏那些纯展示文字不接受系统默认的高对比黄色焦点/选中装饰。
      focusColor: palette.accent.withValues(alpha: 0.08),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: palette.accent,
        selectionColor: palette.accent.withValues(alpha: 0.2),
        selectionHandleColor: palette.accent,
      ),
      dividerTheme: DividerThemeData(
        color: palette.border,
        thickness: 1,
        space: 1,
      ),
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 420),
        decoration: BoxDecoration(
          color: isLight ? palette.ink1 : palette.surface3,
          borderRadius: FocusRadius.allSm,
        ),
        textStyle: font(
          FocusText.meta.copyWith(color: isLight ? Colors.white : palette.ink1),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      ),
      switchTheme: SwitchThemeData(
        // 开关滑块独立配色，深色粉色主题也使用柔白圆圈而非黑色前景。
        thumbColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.disabled)) {
            return colors.onSurface.withValues(alpha: 0.38);
          }
          return states.contains(WidgetState.selected)
              ? const Color(0xFFFFF8F2)
              : colors.onSurfaceVariant;
        }),
      ),
      cardTheme: CardThemeData(
        // 桌面端卡片不加阴影，靠描边表达层级。
        elevation: 0,
        color: colors.surface,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: FocusRadius.allLg,
          side: BorderSide(color: palette.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surface2,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: FocusSpace.md,
          vertical: 10,
        ),
        hintStyle: font(
          FocusText.body.copyWith(color: colors.onSurfaceVariant),
        ),
        border: OutlineInputBorder(
          borderRadius: FocusRadius.allMd,
          borderSide: BorderSide(color: palette.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: FocusRadius.allMd,
          borderSide: BorderSide(color: palette.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: FocusRadius.allMd,
          borderSide: BorderSide(color: colors.primary, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          textStyle: font(FocusText.cardTitle),
          padding: const EdgeInsets.symmetric(
            horizontal: FocusSpace.lg,
            vertical: 12,
          ),
          shape: const RoundedRectangleBorder(borderRadius: FocusRadius.allMd),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          textStyle: font(FocusText.cardTitle),
          foregroundColor: colors.onSurface,
          side: BorderSide(color: palette.borderStrong),
          padding: const EdgeInsets.symmetric(
            horizontal: FocusSpace.lg,
            vertical: 12,
          ),
          shape: const RoundedRectangleBorder(borderRadius: FocusRadius.allMd),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: font(FocusText.cardTitle),
          foregroundColor: colors.primary,
          padding: const EdgeInsets.symmetric(horizontal: FocusSpace.md),
          shape: const RoundedRectangleBorder(borderRadius: FocusRadius.allSm),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: palette.surface3,
        side: BorderSide(color: palette.border),
        labelStyle: font(
          FocusText.meta.copyWith(color: colors.onSurfaceVariant),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        shape: const RoundedRectangleBorder(borderRadius: FocusRadius.allSm),
      ),
      listTileTheme: ListTileThemeData(
        dense: true,
        minVerticalPadding: FocusSpace.sm,
        titleTextStyle: font(
          FocusText.cardTitle.copyWith(color: colors.onSurface),
        ),
        subtitleTextStyle: font(
          FocusText.caption.copyWith(color: colors.onSurfaceVariant),
        ),
        shape: const RoundedRectangleBorder(borderRadius: FocusRadius.allSm),
      ),
      appBarTheme: AppBarTheme(
        systemOverlayStyle: systemOverlayStyle(brightness),
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: font(
          FocusText.sectionTitle.copyWith(color: colors.onSurface),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: palette.surface,
        indicatorColor: palette.accentSoft,
        selectedIconTheme: IconThemeData(color: colors.primary, size: 22),
        unselectedIconTheme: IconThemeData(
          color: colors.onSurfaceVariant,
          size: 22,
        ),
        selectedLabelTextStyle: font(
          FocusText.meta.copyWith(
            color: colors.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
        unselectedLabelTextStyle: font(
          FocusText.meta.copyWith(color: colors.onSurfaceVariant),
        ),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thickness: WidgetStateProperty.all(8),
        radius: const Radius.circular(FocusRadius.pill),
        thumbColor: WidgetStateProperty.resolveWith<Color>((states) {
          final double alpha = states.contains(WidgetState.hovered)
              ? 0.34
              : 0.2;
          return colors.onSurface.withValues(alpha: alpha);
        }),
      ),
    );
  }

  /// 桌面字号档位：正文 13.5、行高 1.65，比移动端紧一档。
  ///
  /// 传入 [fontFamily] 时整份文字主题统一换字；`FocusText` 常量本身不带字族，
  /// 会在 `Text` 合并默认样式时继承这里的字体。
  static TextTheme _textTheme(ColorScheme colors, String? fontFamily) {
    TextStyle base(TextStyle style) => style.copyWith(color: colors.onSurface);
    final TextTheme theme = TextTheme(
      headlineSmall: base(FocusText.pageTitle),
      titleLarge: base(FocusText.pageTitle),
      titleMedium: base(FocusText.sectionTitle),
      titleSmall: base(FocusText.cardTitle),
      bodyLarge: base(FocusText.body),
      bodyMedium: base(FocusText.body),
      bodySmall: base(
        FocusText.caption.copyWith(color: colors.onSurfaceVariant),
      ),
      labelLarge: base(FocusText.cardTitle),
      labelMedium: base(FocusText.meta),
      labelSmall: base(FocusText.meta.copyWith(color: colors.onSurfaceVariant)),
    );
    return fontFamily == null ? theme : theme.apply(fontFamily: fontFamily);
  }
}

/// 保留未经明暗模式调整的主题色，让背景装饰准确跟随用户选择。
class AppThemeAccent extends ThemeExtension<AppThemeAccent> {
  /// 保存本次主题的原始强调色。
  const AppThemeAccent({required this.seedColor});

  final Color seedColor;

  /// 判断用户是否选中了国庆红，避免深色主题调亮后的颜色影响识别。
  bool get isNationalDay => seedColor == AppTheme.nationalDayRed;

  /// 创建更新强调色的主题扩展副本。
  @override
  AppThemeAccent copyWith({Color? seedColor}) =>
      AppThemeAccent(seedColor: seedColor ?? this.seedColor);

  /// 在主题切换动画中平滑过渡原始强调色。
  @override
  AppThemeAccent lerp(covariant AppThemeAccent? other, double t) {
    if (other == null) return this;
    return AppThemeAccent(
      seedColor: Color.lerp(seedColor, other.seedColor, t)!,
    );
  }
}
