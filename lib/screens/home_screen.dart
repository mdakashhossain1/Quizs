import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../l10n/app_strings.dart';
import '../screens/offerwall_screen.dart';
import '../services/app_update_service.dart';
import '../services/auth_service.dart';
import '../services/profile_stats_service.dart';
import '../services/silencio_service.dart';
import '../services/two_captcha_service.dart';
import '../widgets/design_widgets.dart';
import '../widgets/illustration.dart';
import '../widgets/quiz_bottom_nav.dart';
import '../widgets/shimmer_loading.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  ProfileStats _stats = ProfileStats.empty;
  bool _statsLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppUpdateService.instance.checkForUpdate();
    });
  }

  Future<void> _loadStats() async {
    try {
      final stats = await ProfileStatsService.instance.fetch();
      if (mounted) setState(() { _stats = stats; _statsLoading = false; });
    } catch (_) {
      if (mounted) setState(() => _statsLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: AppLanguage.instance,
    builder: (context, _) => DesignCanvas(
      adTop: 975,
      adAfter: 960,
      color: const Color(0xFFFCFAFE),
      bottomNav: QuizBottomNav(
        initialIndex: 0,
        onTabSelected: (index) {
          if (index == 2) {
            Navigator.pushNamed(context, '/offerwall');
            return;
          }
          if (index == 1) {
            Navigator.pushNamed(context, '/categories');
          } else if (index == 3) {
            Navigator.pushNamed(context, '/attendance');
          } else if (index == 4) {
            Navigator.pushNamed(context, '/profile');
          }
        },
      ),
      children: [
        at(
          188,
          391,
          283.291,
          609.491,
          Center(
            child: SizedBox(
              width: 249,
              height: 596,
              child: Transform.rotate(
                angle: 3.34 * math.pi / 180,
                child: const OutlineWord(
                  text: '?',
                  size: 500,
                  family: 'HappySchool',
                  color: Color(0x4044ED77),
                ),
              ),
            ),
          ),
        ),
        at(
          -83,
          359,
          258.586,
          383.339,
          Center(
            child: SizedBox(
              width: 137.1,
              height: 357.6,
              child: Transform.rotate(
                angle: -21.46 * math.pi / 180,
                child: const OutlineWord(
                  text: '?',
                  size: 300,
                  family: 'HappySchool',
                  color: Color(0x286900C5),
                ),
              ),
            ),
          ),
        ),
        at(0, -89, 412, 467, const PurpleHeader(home: true)),
        label(
          'Quizs',
          28,
          29,
          32,
          family: 'Quizlo',
          color: Colors.white,
          lineHeight: 1.44,
        ),
        asset(
          '1-2_imgNotification11.png',
          349,
          39,
          25,
          25,
          color: Colors.white,
        ),
        at(
          336,
          27,
          48,
          48,
          DesignAction(
            label: 'Notifications',
            onTap: () => Navigator.of(context).pushNamed('/notifications'),
          ),
        ),
        panel(48, 90, 318, 82, Colors.white, radius: 13),
        label(
          AppStrings.t('welcome'),
          71,
          109,
          15,
          family: 'Quicksand',
          lineHeight: 1.25,
        ),
        // Show only first name; auto-shrink font if it's still long.
        at(
          66,
          116,
          170,
          44,
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              AuthService.instance.userName
                  .trim()
                  .split(RegExp(r'\s+'))
                  .first,
              style: const TextStyle(
                fontFamily: 'Quizlo',
                fontSize: 32,
                color: Color(0xFF6900C5),
                height: 1.44,
              ),
            ),
          ),
        ),
        label(
          '${AppStrings.t('level_label')} ${_stats.level}',
          252,
          113,
          24,
          weight: FontWeight.w800,
          color: const Color(0xFF8400B1),
        ),
        // Tap the welcome panel to open the profile screen.
        action(context, 'Profile', '/profile', 48, 90, 318, 82),
        at(
          47,
          204,
          139,
          142,
          AnimatedSection(
            delay: const Duration(milliseconds: 50),
            child: _statsLoading
                ? const HomeRankCardShimmer()
                : _RankCard(rank: _stats.rank),
          ),
        ),
        at(
          227,
          204,
          139,
          142,
          AnimatedSection(
            delay: const Duration(milliseconds: 80),
            child: _statsLoading
                ? const HomeRankCardShimmer()
                : _RankCard(rank: _stats.rank, achievement: true),
          ),
        ),
        action(context, 'Leaderboard', '/results', 47, 204, 139, 142),
        action(context, 'Achievements', '/achievements', 227, 204, 139, 142),
        label(
          AppStrings.t('quiz_category'),
          36,
          405,
          20,
          weight: FontWeight.w800,
          color: QuizColors.purple,
        ),
        action(context, 'Browse categories', '/categories', 36, 405, 340, 30),
        at(20, 448, 372, 105, const HomeCategoriesRow()),
        at(
          37,
          576,
          337,
          155,
          const AnimatedSection(
            delay: Duration(milliseconds: 140),
            child: _DailyChallenge(),
          ),
        ),
        action(context, 'Join a Quiz', '/categories', 37, 576, 337, 155),
        for (final (x, provider) in const [
          (37.0, OfferwallProvider.pubscale),
          (212.0, null),
        ]) ...[
          at(
            x,
            745,
            162,
            118,
            AnimatedSection(
              delay: const Duration(milliseconds: 160),
              child: _HomeOfferwallCard(provider: provider),
            ),
          ),
          at(
            x,
            745,
            162,
            118,
            DesignAction(
              label: provider == null
                  ? '2Captcha'
                  : 'PubScale ${AppStrings.t('offerwall')}',
              onTap: () => provider == null
                  ? openTwoCaptcha(context)
                  : Navigator.of(
                      context,
                    ).pushNamed('/offerwall', arguments: provider),
            ),
          ),
        ],
        at(
          37,
          877,
          337,
          72,
          const AnimatedSection(
            delay: Duration(milliseconds: 180),
            child: _HomeSilencioCard(),
          ),
        ),
        at(
          37,
          877,
          337,
          72,
          DesignAction(
            label: 'Silencio AI',
            onTap: () => openSilencio(context),
          ),
        ),
      ],
    ),
  );
}

class _RankCard extends StatelessWidget {
  const _RankCard({required this.rank, this.achievement = false});

  /// Backend-computed leaderboard position (roadmap §12); 0 means not
  /// loaded yet.
  final int rank;
  final bool achievement;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      panel(0, 9, 139, 133, Colors.white, radius: 31),
      at(
        5,
        14,
        129,
        75,
        ClipRRect(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(29),
            bottom: Radius.circular(8),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: achievement
                    ? const Alignment(.571, -1.488)
                    : const Alignment(.524, -1.494),
                end: achievement
                    ? const Alignment(-.571, 1.488)
                    : const Alignment(-.524, 1.494),
                stops: achievement
                    ? const [.26583, .93818]
                    : const [.25472, .96427],
                colors: achievement
                    ? [const Color(0xFFE0FF54), const Color(0xFF68C814)]
                    : [const Color(0xFFBF00FF), const Color(0xFF730099)],
              ),
            ),
            child: Stack(
              children: [
                at(
                  -37,
                  achievement ? -97 : -102,
                  203,
                  203,
                  Opacity(
                    opacity: achievement ? .41 : .16,
                    child: const FigmaAsset('1-2_imgRadialLines2.png'),
                  ),
                ),
                at(
                  0,
                  68,
                  129,
                  7,
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x00000000), Color(0x40000000)],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      at(
        achievement ? 42 : 37,
        achievement ? 0 : 3,
        achievement ? 56 : 66,
        achievement ? 56 : 66,
        Illustration(
          achievement ? '1-2_imgTrophy21.png' : '1-2_imgRank1.png',
          shadows: [
            BoxShadow(
              offset: achievement ? const Offset(-2, 2) : const Offset(-1, 0),
              blurRadius: achievement ? 4 : 2.3,
              color: const Color(0x40000000),
            ),
          ],
          innerShadows: achievement
              ? [
                  const BoxShadow(
                    offset: Offset(0, 4),
                    blurRadius: 4,
                    color: Color(0x40000000),
                  ),
                ]
              : [
                  const BoxShadow(
                    offset: Offset(-2, 2),
                    blurRadius: 2.2,
                    color: Color(0xB3FFFFFF),
                  ),
                  const BoxShadow(
                    offset: Offset(2, -2),
                    blurRadius: 2.1,
                    color: Color(0x5C000000),
                  ),
                ],
        ),
      ),
      label(
        achievement ? AppStrings.t('achievement') : AppStrings.t('leaderboard'),
        achievement ? 31 : 27,
        67,
        12,
        weight: FontWeight.w600,
        color: achievement ? Colors.black : Colors.white,
      ),
      label(
        rank > 0 ? '${AppStrings.t('rank_label')} $rank' : '',
        27,
        98,
        20,
        weight: FontWeight.w800,
        color: achievement ? const Color(0xFF8BBE00) : const Color(0xFFBF00FF),
      ),
    ],
  );
}

class _DailyChallenge extends StatelessWidget {
  const _DailyChallenge();

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(15),
    child: Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF5A0096), Color(0xFF9100FF)],
              ),
            ),
          ),
        ),
        at(
          -113,
          -390,
          618,
          619,
          const ColorFiltered(
            colorFilter: ColorFilter.mode(Color(0xFF7900CD), BlendMode.color),
            child: FigmaAsset(
              '1-2_img73274TeachingSchoolElementsLearningDownloadHqPng2.png',
            ),
          ),
        ),
        at(
          0,
          147,
          337,
          8,
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x00480060), Color(0xFF480060)],
              ),
            ),
          ),
        ),
        label(
          AppStrings.t('daily_challenge'),
          36,
          31,
          24,
          family: 'DaysOne',
          color: Colors.white,
          lineHeight: .96,
        ),
        panel(
          36,
          100,
          AppLanguage.instance.isHindi ? 136 : 107,
          26,
          Colors.white,
          radius: 13,
        ),
        label(
          AppStrings.t('join_a_quiz'),
          45,
          104,
          15,
          family: 'DaysOne',
          lineHeight: 1.192,
        ),
        asset('1-2_imgVector1.svg', 205, 25, 99.716, 108),
        asset('1-2_imgVector2.svg', 203.8, 22.8, 100.115, 106.86),
        _question(
          '?',
          231,
          17,
          85,
          3.34,
          const Color(0xFF44ED77),
          const Color(0xFF306B42),
        ),
        _question(
          '?',
          208,
          45,
          48,
          -11.91,
          const Color(0xFFFADF14),
          const Color(0xFFDE9000),
        ),
        _question(
          '?',
          265,
          51,
          48,
          8.65,
          const Color(0xFFD24DFE),
          const Color(0xFF8400B1),
        ),
        for (final p in [
          const Offset(238, 36),
          const Offset(275, 41),
          const Offset(213, 51),
          const Offset(294, 62),
        ])
          at(p.dx, p.dy, 3, 6, const FigmaAsset('1-2_imgVector3.svg')),
      ],
    ),
  );

  Widget _question(
    String text,
    double x,
    double y,
    double size,
    double angle,
    Color top,
    Color bottom,
  ) => at(
    x,
    y,
    size * .53,
    size * 1.2,
    Transform.rotate(
      angle: angle * math.pi / 180,
      child: ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, bottom],
        ).createShader(bounds),
        child: Text(
          text,
          style: TextStyle(
            fontFamily: 'HappySchool',
            fontSize: size,
            height: 1.192,
            color: Colors.white,
          ),
        ),
      ),
    ),
  );
}

class _HomeOfferwallCard extends StatelessWidget {
  const _HomeOfferwallCard({required this.provider});

  /// Null renders the 2Captcha referral card.
  final OfferwallProvider? provider;

  Widget _logo({required double height, double? width}) => provider == null
      ? SizedBox(
          width: width,
          height: height,
          child: const FittedBox(
            alignment: Alignment.centerLeft,
            child: Text(
              '2Captcha',
              style: TextStyle(
                fontFamily: 'DaysOne',
                fontSize: 18,
                color: Colors.white,
              ),
            ),
          ),
        )
      : SvgPicture.asset(
          'assets/figma/pubscale_logo_white.svg',
          width: width,
          height: height,
        );

  @override
  Widget build(BuildContext context) {
    final isTwoCaptcha = provider == null;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isTwoCaptcha
                      ? const [
                          Color(0xFF1B1530),
                          Color(0xFF3A1673),
                          Color(0xFF7A2E8E),
                        ]
                      : const [
                          Color(0xFF28024D),
                          Color(0xFF5B1194),
                          Color(0xFF135A52),
                        ],
                ),
              ),
            ),
          ),
          Positioned(
            right: -18,
            top: -12,
            child: Opacity(opacity: 0.12, child: _logo(width: 96, height: 96)),
          ),
          if (isTwoCaptcha)
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF5FC3BA),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'NEW',
                  style: TextStyle(
                    color: Color(0xFF0F2623),
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _logo(height: 20),
                const SizedBox(height: 6),
                Text(
                  AppStrings.t(
                    isTwoCaptcha ? 'two_captcha_title' : 'offerwall',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'DaysOne',
                    fontSize: 15,
                    color: Colors.white,
                    letterSpacing: 0.3,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF5FC3BA),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        AppLanguage.instance.isHindi ? 'खोलें' : 'Open',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          color: Color(0xFF0F2623),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 14,
                        color: Color(0xFF0F2623),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned.fill(child: _ShineSweep(phase: isTwoCaptcha ? 0.5 : 0)),
        ],
      ),
    );
  }
}

class _HomeSilencioCard extends StatelessWidget {
  const _HomeSilencioCard();

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0F2623), Color(0xFF135A52), Color(0xFF3A1673)],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 14, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Silencio AI',
                      style: TextStyle(
                        fontFamily: 'DaysOne',
                        fontSize: 18,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppStrings.t('silencio_title'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF5FC3BA),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      AppLanguage.instance.isHindi ? 'खोलें' : 'Open',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: Color(0xFF0F2623),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 14,
                      color: Color(0xFF0F2623),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Positioned.fill(child: _ShineSweep(phase: 0.25)),
      ],
    ),
  );
}

class _ShineSweep extends StatefulWidget {
  const _ShineSweep({this.phase = 0});

  final double phase;

  @override
  State<_ShineSweep> createState() => _ShineSweepState();
}

class _ShineSweepState extends State<_ShineSweep>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return const SizedBox.shrink();
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = (_controller.value + widget.phase) % 1;
          const sweepPortion = 0.5;
          if (t > sweepPortion) return const SizedBox.shrink();
          final progress = Curves.easeInOut.transform(t / sweepPortion);
          return DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0),
                  Colors.white.withValues(alpha: 0.22),
                  Colors.white.withValues(alpha: 0),
                ],
                stops: const [0.38, 0.5, 0.62],
                transform: _SlideGradient(progress),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SlideGradient extends GradientTransform {
  const _SlideGradient(this.progress);

  final double progress;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * (2.4 * progress - 1.2), 0, 0);
}
