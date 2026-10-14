import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'sections/polyglot_section.dart';
import 'sections/emoji_section.dart';
import 'sections/metrics_section.dart';
import 'sections/custom_fonts_section.dart';
import 'sections/benefits_section.dart';
import 'side_by_side_sync.dart';
import 'web_paragraph_detection.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  late AnimationController _bgAnimationController;
  late final ScrollController _scrollController;
  bool _isApplyingRemoteScroll = false;

  final List<(_SectionInfo, Widget)> _sections = [
    (
      const _SectionInfo(
        title: 'Polyglot Text',
        subtitle: 'Multi-script layout without fallback fonts',
        icon: Icons.translate,
      ),
      const PolyglotSection(),
    ),
    (
      const _SectionInfo(
        title: 'Native Emojis',
        subtitle: 'High-fidelity platform rendering',
        icon: Icons.emoji_emotions_outlined,
      ),
      const EmojiSection(),
    ),
    (
      const _SectionInfo(
        title: 'Metrics X-Ray',
        subtitle: 'Precision text cluster visualization',
        icon: Icons.biotech_outlined,
      ),
      const MetricsSection(),
    ),
    (
      const _SectionInfo(
        title: 'Asset Fonts',
        subtitle: 'Custom font support in WebParagraph',
        icon: Icons.font_download_outlined,
      ),
      const CustomFontsSection(),
    ),
    (
      const _SectionInfo(
        title: 'The Benefits',
        subtitle: 'Engine architecture & payload size',
        icon: Icons.speed_outlined,
      ),
      const BenefitsSection(),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _selectedIndex = initialSectionFromUrl(_sections.length);
    _scrollController = ScrollController()..addListener(_onLocalScroll);
    SideBySideSync.instance.addListener(_onSyncMessage);
    // Continuous animation for the mesh background
    _bgAnimationController = AnimationController(
      duration: const Duration(seconds: 15),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    SideBySideSync.instance.removeListener(_onSyncMessage);
    _scrollController.removeListener(_onLocalScroll);
    _scrollController.dispose();
    _bgAnimationController.dispose();
    super.dispose();
  }

  void _onLocalScroll() {
    if (_isApplyingRemoteScroll || !_scrollController.hasClients) {
      return;
    }
    SideBySideSync.instance.sendScroll(_scrollController.offset);
  }

  void _onSyncMessage(SyncMessage message) {
    if (message is SectionSyncMessage) {
      final targetIndex = message.sectionIndex;
      if (targetIndex >= 0 &&
          targetIndex < _sections.length &&
          targetIndex != _selectedIndex) {
        setState(() {
          _selectedIndex = targetIndex;
        });
        if (_scrollController.hasClients) {
          _isApplyingRemoteScroll = true;
          _scrollController.jumpTo(0);
          _isApplyingRemoteScroll = false;
        }
      }
    } else if (message is ScrollSyncMessage) {
      if (!_scrollController.hasClients) {
        return;
      }
      final position = _scrollController.position;
      final clamped = message.offset.clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      );
      if ((position.pixels - clamped).abs() < 0.5) {
        return;
      }
      _isApplyingRemoteScroll = true;
      _scrollController.jumpTo(clamped);
      _isApplyingRemoteScroll = false;
    }
  }

  void _selectSection(int index) {
    if (_selectedIndex == index) {
      return;
    }
    setState(() {
      _selectedIndex = index;
    });
    if (_scrollController.hasClients) {
      _isApplyingRemoteScroll = true;
      _scrollController.jumpTo(0);
      _isApplyingRemoteScroll = false;
    }
    SideBySideSync.instance.sendSection(index);
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 800;
    final isEnabled = isWebParagraphEnabled();
    final supportsTextClusters = browserSupportsTextClusters();
    final isWpRequested = isWebParagraphRequested();
    final isEmbedded = isEmbeddedInSideBySide();

    return Scaffold(
      backgroundColor: const Color(0xFF07080B),
      body: Stack(
        children: [
          // 1. Glowing Mesh Gradient Background
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _bgAnimationController,
              builder: (context, child) {
                return CustomPaint(
                  painter: _MeshBackgroundPainter(
                    animationValue: _bgAnimationController.value,
                  ),
                );
              },
            ),
          ),

          // 2. Main Layout (Sidebar + Body)
          Row(
            children: [
              if (!isMobile) _buildSidebar(context),
              Expanded(
                child: CustomScrollView(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    // Styled SliverAppBar
                    SliverAppBar(
                      floating: true,
                      pinned: true,
                      elevation: 0,
                      stretch: true,
                      expandedHeight: isMobile ? 140.0 : 110.0,
                      backgroundColor:
                          const Color(0xFF07080B).withValues(alpha: 0.7),
                      actions: [
                        if (isMobile && !isEmbedded) ...[
                          Center(
                            child: _StatusBadge(
                              isEnabled: isEnabled,
                              supportsTextClusters: supportsTextClusters,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Center(
                            child: OutlinedButton(
                              onPressed: () =>
                                  _toggleMode(isEnabled ? 'ck' : 'wp'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.2),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              child: Text(
                                isEnabled ? 'USE CK' : 'USE WP',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        if (!isEmbedded)
                          Padding(
                            padding: EdgeInsets.only(
                              right: isMobile ? 12.0 : 20.0,
                              top: isMobile ? 0.0 : 8.0,
                            ),
                            child: Center(
                              child: OutlinedButton.icon(
                                onPressed: () => _toggleMode('sbs'),
                                icon: const Icon(
                                  Icons.vertical_split_outlined,
                                  size: 14,
                                  color: Colors.cyan,
                                ),
                                label: Text(
                                  isMobile ? 'COMPARE' : 'SIDE-BY-SIDE',
                                  style: const TextStyle(
                                    color: Colors.cyan,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  side: BorderSide(
                                    color: Colors.cyan.withValues(alpha: 0.35),
                                  ),
                                  backgroundColor:
                                      Colors.cyan.withValues(alpha: 0.08),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: isMobile ? 8 : 12,
                                    vertical: isMobile ? 6 : 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                      flexibleSpace: FlexibleSpaceBar(
                        stretchModes: const [StretchMode.zoomBackground],
                        background: Container(
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: Colors.white.withValues(alpha: 0.05),
                                width: 1,
                              ),
                            ),
                          ),
                        ),
                        titlePadding: EdgeInsets.only(
                          left: isEmbedded ? 20.0 : 32.0,
                          bottom: isMobile ? 68.0 : 16.0,
                        ),
                        title: const Text(
                          'TEXT COMPARISON DEMO',
                          style: TextStyle(
                            letterSpacing: 2.5,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            color: Colors.white,
                            shadows: [
                              Shadow(
                                color: Colors.black45,
                                offset: Offset(0, 2),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                        ),
                      ),
                      bottom: isMobile
                          ? PreferredSize(
                              preferredSize: const Size.fromHeight(60),
                              child: _buildMobileTabs(),
                            )
                          : null,
                    ),

                    // Page Content
                    SliverPadding(
                      padding: EdgeInsets.symmetric(
                          horizontal: isEmbedded ? 20.0 : 32.0, vertical: 24.0),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Engine Context Banner
                            _buildContextBanner(
                              isEnabled: isEnabled,
                              supportsTextClusters: supportsTextClusters,
                              isWpRequested: isWpRequested,
                            ),
                            const SizedBox(height: 16),
                            _sections[_selectedIndex].$2,
                            const SizedBox(height: 60), // bottom spacing
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildContextBanner({
    required bool isEnabled,
    required bool supportsTextClusters,
    required bool isWpRequested,
  }) {
    final isUnsupportedFallback =
        !isEnabled && !supportsTextClusters && isWpRequested;

    final Color bgColor;
    final Color borderColor;
    final Color accentColor;
    final IconData icon;
    final String title;
    final String description;

    if (isEnabled) {
      bgColor = const Color(0xFF101C1A).withValues(alpha: 0.8);
      borderColor = Colors.green.withValues(alpha: 0.2);
      accentColor = Colors.greenAccent;
      icon = Icons.offline_bolt_rounded;
      title = 'ACTIVE: CHROMIUM TEXT CLUSTERS ENGINE (WEBPARAGRAPH)';
      description =
          'Flutter is bypassing HarfBuzz/FreeType WASM layers and delegating text shaping and rasterization directly to the browser\'s native C++ engine.';
    } else if (isUnsupportedFallback) {
      bgColor = const Color(0xFF1F1012).withValues(alpha: 0.85);
      borderColor = Colors.redAccent.withValues(alpha: 0.35);
      accentColor = Colors.redAccent;
      icon = Icons.error_outline_rounded;
      title =
          'TEXT CLUSTERS API NOT DETECTED — FALLING BACK TO NORMAL CANVASKIT';
      description =
          'WebParagraph requires Chromium\'s experimental Canvas Text Clusters API. Enable chrome://flags/#enable-experimental-web-platform-features (or launch Chrome with --enable-experimental-web-platform-features) and reload.';
    } else {
      bgColor = const Color(0xFF1C1410).withValues(alpha: 0.8);
      borderColor = Colors.amber.withValues(alpha: 0.2);
      accentColor = Colors.amberAccent;
      icon = Icons.warning_amber_rounded;
      title = 'ACTIVE: NORMAL CANVASKIT SHAPING ENGINE (SKPARAGRAPH)';
      description =
          'Flutter is shaping and rasterizing text inside WebAssembly (HarfBuzz + FreeType) using font files downloaded over the network.';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: accentColor,
            size: 24,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: accentColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                      color: Colors.white70, fontSize: 11, height: 1.3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar(BuildContext context) {
    final isEnabled = isWebParagraphEnabled();
    final supportsTextClusters = browserSupportsTextClusters();
    final isEmbedded = isEmbeddedInSideBySide();

    return Container(
      width: isEmbedded ? 235 : 300,
      decoration: BoxDecoration(
        color: const Color(0xFF0D0F14).withValues(alpha: 0.85),
        border: Border(
          right: BorderSide(
            color: Colors.white.withValues(alpha: 0.06),
            width: 1,
          ),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight,
              ),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Sidebar Header
                    Padding(
                      padding: EdgeInsets.only(
                        left: isEmbedded ? 18.0 : 28.0,
                        top: isEmbedded ? 28.0 : 40.0,
                        right: isEmbedded ? 18.0 : 28.0,
                        bottom: 24.0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'WEB\nPARAGRAPH',
                            style: TextStyle(
                              fontSize: isEmbedded ? 22 : 28,
                              fontWeight: FontWeight.w900,
                              height: 0.85,
                              letterSpacing: -1,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.cyan.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                      color:
                                          Colors.cyan.withValues(alpha: 0.3)),
                                ),
                                child: const Text(
                                  'DEMO APP',
                                  style: TextStyle(
                                    color: Colors.cyan,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                              ),
                              _StatusBadge(
                                isEnabled: isEnabled,
                                supportsTextClusters: supportsTextClusters,
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // Engine Toggle Buttons
                          const Text(
                            'ENGINE SELECTION',
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                              color: Colors.white24,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: _ModeButton(
                                  label: 'Normal CK',
                                  active: !isEnabled,
                                  allowTapWhenActive: isEmbedded,
                                  onPressed: () => _toggleMode('ck'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _ModeButton(
                                  label: 'WebParagraph',
                                  active: isEnabled,
                                  allowTapWhenActive: isEmbedded,
                                  onPressed: () => _toggleMode('wp'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: _ModeButton(
                              label: isEmbedded
                                  ? 'Exit Side-by-Side'
                                  : 'Side-by-Side (CK vs WP)',
                              active: isEmbedded,
                              allowTapWhenActive: true,
                              onPressed: () => _toggleMode(
                                isEmbedded ? (isEnabled ? 'wp' : 'ck') : 'sbs',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: Colors.white10),
                    const SizedBox(height: 16),

                    // Navigation Links
                    for (int index = 0; index < _sections.length; index++)
                      _SidebarTile(
                        title: _sections[index].$1.title,
                        subtitle: _sections[index].$1.subtitle,
                        icon: _sections[index].$1.icon,
                        isSelected: _selectedIndex == index,
                        onTap: () => _selectSection(index),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _toggleMode(String mode) {
    navigateToEngineMode(mode, _selectedIndex);
  }

  Widget _buildMobileTabs() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: List.generate(_sections.length, (index) {
          final info = _sections[index].$1;
          final isSelected = _selectedIndex == index;
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ChoiceChip(
              label: Text(info.title),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) _selectSection(index);
              },
              selectedColor: Colors.cyan.withValues(alpha: 0.15),
              backgroundColor: const Color(0xFF14161D),
              side: BorderSide(
                color: isSelected
                    ? Colors.cyan.withValues(alpha: 0.3)
                    : Colors.white.withValues(alpha: 0.05),
              ),
              labelStyle: TextStyle(
                fontSize: 12,
                color: isSelected ? Colors.cyan : Colors.white38,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _SidebarTile extends StatefulWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _SidebarTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_SidebarTile> createState() => _SidebarTileState();
}

class _SidebarTileState extends State<_SidebarTile> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final accentColor = widget.isSelected ? Colors.cyan : Colors.white38;
    final titleColor = widget.isSelected
        ? Colors.white
        : (_isHovered ? Colors.white70 : Colors.white38);
    final subtitleColor = widget.isSelected
        ? Colors.cyan.withValues(alpha: 0.7)
        : (_isHovered ? Colors.white30 : Colors.white12);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: widget.isSelected
                ? Colors.cyan.withValues(alpha: 0.08)
                : (_isHovered
                    ? Colors.white.withValues(alpha: 0.02)
                    : Colors.transparent),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: widget.isSelected
                  ? Colors.cyan.withValues(alpha: 0.2)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              // Left glowing vertical line
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 3,
                height: widget.isSelected ? 24 : 0,
                decoration: BoxDecoration(
                  color: Colors.cyan,
                  borderRadius: BorderRadius.circular(2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.cyan.withValues(alpha: 0.8),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: widget.isSelected ? 12 : 0,
              ),

              // Icon with slide via AnimatedPadding
              AnimatedPadding(
                padding: EdgeInsets.only(
                    left: _isHovered && !widget.isSelected ? 4.0 : 0.0),
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                child: Icon(
                  widget.icon,
                  size: 20,
                  color: accentColor,
                ),
              ),
              const SizedBox(width: 16),

              // Text details with slide via AnimatedPadding
              Expanded(
                child: AnimatedPadding(
                  padding: EdgeInsets.only(
                      left: _isHovered && !widget.isSelected ? 4.0 : 0.0),
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: widget.isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: titleColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.subtitle,
                        style: TextStyle(
                          fontSize: 10,
                          color: subtitleColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeButton extends StatefulWidget {
  final String label;
  final bool active;
  final bool allowTapWhenActive;
  final VoidCallback onPressed;

  const _ModeButton({
    required this.label,
    required this.active,
    required this.allowTapWhenActive,
    required this.onPressed,
  });

  @override
  State<_ModeButton> createState() => _ModeButtonState();
}

class _ModeButtonState extends State<_ModeButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final canTap = !widget.active || widget.allowTapWhenActive;
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: canTap ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: canTap ? widget.onPressed : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: widget.active
                ? Colors.cyan.withValues(alpha: 0.12)
                : (_isHovered
                    ? Colors.white.withValues(alpha: 0.03)
                    : Colors.transparent),
            border: Border.all(
              color: widget.active
                  ? Colors.cyan.withValues(alpha: 0.4)
                  : Colors.white.withValues(alpha: 0.08),
            ),
            borderRadius: BorderRadius.circular(6),
            boxShadow: [
              if (widget.active)
                BoxShadow(
                  color: Colors.cyan.withValues(alpha: 0.05),
                  blurRadius: 8,
                ),
            ],
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              color: widget.active ? Colors.white : Colors.white38,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatefulWidget {
  final bool isEnabled;
  final bool supportsTextClusters;

  const _StatusBadge({
    required this.isEnabled,
    required this.supportsTextClusters,
  });

  @override
  State<_StatusBadge> createState() => _StatusBadgeState();
}

class _StatusBadgeState extends State<_StatusBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.isEnabled
        ? Colors.greenAccent
        : (widget.supportsTextClusters
            ? Colors.orangeAccent
            : Colors.redAccent);
    final label = widget.isEnabled
        ? 'ENABLED'
        : (widget.supportsTextClusters ? 'DISABLED' : 'NOT SUPPORTED');

    return Tooltip(
      message: widget.isEnabled
          ? 'WebParagraph is active'
          : (widget.supportsTextClusters
              ? 'Browser supports WebParagraph but it is not enabled'
              : 'Browser does not support Text Clusters API'),
      child: AnimatedBuilder(
        animation: _pulseController,
        builder: (context, child) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color:
                    color.withValues(alpha: 0.2 + 0.3 * _pulseController.value),
              ),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(
                      alpha: 0.05 + 0.15 * _pulseController.value),
                  blurRadius: 8 * _pulseController.value,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Glowing pulsing indicator dot
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: color,
                        blurRadius: 4 * _pulseController.value + 2,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 8,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SectionInfo {
  final String title;
  final String subtitle;
  final IconData icon;

  const _SectionInfo({
    required this.title,
    required this.subtitle,
    required this.icon,
  });
}

// Custom Painter for the cyber mesh background
class _MeshBackgroundPainter extends CustomPainter {
  final double animationValue;

  _MeshBackgroundPainter({required this.animationValue});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    // Base background dark color
    paint.color = const Color(0xFF06070B);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);

    // Dynamic, moving radial glow 1 (Cyan/Teal) - moves in an orbit
    final double x1 =
        size.width * 0.2 + math.cos(animationValue * 2 * math.pi) * 100;
    final double y1 =
        size.height * 0.3 + math.sin(animationValue * 2 * math.pi) * 80;
    final radius1 = math.min(size.width, size.height) * 0.7;
    final paintGlow1 = Paint()
      ..shader = ui.Gradient.radial(
        Offset(x1, y1),
        radius1,
        [
          Colors.cyan.withValues(alpha: 0.04),
          Colors.transparent,
        ],
      );
    canvas.drawCircle(Offset(x1, y1), radius1, paintGlow1);

    // Dynamic, moving radial glow 2 (Indigo/Purple) - moves in a counter-orbit
    final double x2 = size.width * 0.8 +
        math.cos(-animationValue * 2 * math.pi + math.pi) * 150;
    final double y2 = size.height * 0.7 +
        math.sin(-animationValue * 2 * math.pi + math.pi) * 100;
    final radius2 = math.min(size.width, size.height) * 0.8;
    final paintGlow2 = Paint()
      ..shader = ui.Gradient.radial(
        Offset(x2, y2),
        radius2,
        [
          Colors.indigoAccent.withValues(alpha: 0.03),
          Colors.transparent,
        ],
      );
    canvas.drawCircle(Offset(x2, y2), radius2, paintGlow2);

    // Draw subtle grid lines
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.007)
      ..strokeWidth = 1.0;

    const double step = 60.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _MeshBackgroundPainter oldDelegate) =>
      animationValue != oldDelegate.animationValue;
}
