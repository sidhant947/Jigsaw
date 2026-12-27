import 'dart:io';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../providers.dart';
import 'package:jigsaw/ui/core/widgets/tangible_widgets.dart';
import 'jigsaw_engine.dart';
import 'jigsaw_provider.dart';

class JigsawScreen extends ConsumerStatefulWidget {
  const JigsawScreen({
    super.key,
    required this.levelNumber,
    this.gridSize,
    this.difficulty,
    this.isRandom = false,
    this.selectedImage,
  });

  final int levelNumber;
  final int? gridSize;
  final JigsawDifficulty? difficulty;
  final bool isRandom;
  final String? selectedImage;

  @override
  ConsumerState<JigsawScreen> createState() => _JigsawScreenState();
}

class _JigsawScreenState extends ConsumerState<JigsawScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _celebrationController;

  @override
  void initState() {
    super.initState();
    _celebrationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    Future.microtask(() {
      ref.read(jigsawViewModelProvider.notifier).initGame(
        levelNumber: widget.levelNumber,
        gridSize: widget.gridSize,
        difficulty: widget.difficulty,
        isRandom: widget.isRandom,
        selectedImage: widget.selectedImage,
      );
    });
  }

  @override
  void dispose() {
    _celebrationController.dispose();
    super.dispose();
  }

  bool _isDialogOpen = false;

  Future<bool?> _showLeaveConfirmation(BuildContext context) async {
    if (_isDialogOpen) return false;
    _isDialogOpen = true;
    try {
      return await showDialog<bool>(
        context: context,
        builder: (dialogContext) => Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: TangibleCard(
            color: PastelPalette.surface,
            bevelColor: PastelPalette.neutralBevel,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Icon(
                    Icons.exit_to_app_rounded,
                    size: 48,
                    color: PastelPalette.peach,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Leave Game?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: PastelPalette.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Are you sure you want to leave? Your progress in this puzzle will be lost.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: PastelPalette.textMuted,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: TangibleButton(
                        height: 46,
                        color: PastelPalette.locked,
                        bevelColor: PastelPalette.lockedBevel,
                        elevation: 3,
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Cancel',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: PastelPalette.textDark,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TangibleButton(
                        height: 46,
                        color: PastelPalette.peach,
                        bevelColor: PastelPalette.peachBevel,
                        elevation: 3,
                        onPressed: () => Navigator.pop(dialogContext, true),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Leave',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: PastelPalette.peachText,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    } finally {
      _isDialogOpen = false;
    }
  }

  Widget _buildTilePiece({
    required int pieceIndex,
    required int n,
    required double boardSize,
    required double tileSize,
    required double spacing,
    required String imagePath,
    bool isSelected = false,
    bool isLockedCorrect = false,
    bool isFinalStretch = false,
    double flashStrength = 0.0,
  }) {
    final correctCol = pieceIndex % n;
    final correctRow = pieceIndex ~/ n;

    final borderColor = flashStrength > 0.05
        ? Color.lerp(PastelPalette.mint, Colors.white, flashStrength * 0.6)!
        : isSelected
            ? PastelPalette.mint
            : isFinalStretch
                ? PastelPalette.peach
                : isLockedCorrect
                    ? PastelPalette.mint.withValues(alpha: 0.55)
                    : Colors.white.withValues(alpha: 0.35);

    final borderWidth = flashStrength > 0.05
        ? 1.5 + 2.0 * flashStrength
        : isSelected
            ? 2.5
            : isFinalStretch
                ? 2.0
                : isLockedCorrect
                    ? 1.2
                    : 0.5;

    return Container(
      width: tileSize,
      height: tileSize,
      decoration: BoxDecoration(
        boxShadow: spacing <= 0.05
            ? null
            : isSelected
                ? [
                    BoxShadow(
                      color: PastelPalette.mintBevel.withValues(alpha: 0.6),
                      offset: const Offset(0, 4),
                      blurRadius: 4,
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      offset: const Offset(0, 1),
                      blurRadius: 1,
                    ),
                  ],
      ),
      child: ClipRect(
        child: Stack(
          children: [
            Positioned(
              left: -correctCol * (tileSize + spacing),
              top: -correctRow * (tileSize + spacing),
              width: boardSize,
              height: boardSize,
              child: imagePath.startsWith('assets/')
                  ? Image.asset(
                      imagePath,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: PastelPalette.locked,
                        child: Center(
                          child: Icon(Icons.broken_image, color: PastelPalette.lockedText),
                        ),
                      ),
                    )
                  : Image.file(
                      File(imagePath),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: PastelPalette.locked,
                        child: Center(
                          child: Icon(Icons.broken_image, color: PastelPalette.lockedText),
                        ),
                      ),
                    ),
            ),
            if (flashStrength > 0.01)
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.white.withValues(alpha: 0.32 * flashStrength),
                ),
              ),
            if (spacing > 0.05)
              Container(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: borderColor,
                    width: borderWidth,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(appSkinProvider);
    final state = ref.watch(jigsawViewModelProvider);
    final notifier = ref.read(jigsawViewModelProvider.notifier);

    ref.listen<JigsawState>(jigsawViewModelProvider, (previous, next) {
      if (next.isSolved && !(previous?.isSolved ?? false)) {
        HapticFeedback.heavyImpact();
        _celebrationController.forward(from: 0);
        if (!widget.isRandom) {
          ref.read(homeViewModelProvider.notifier).completeLevel(widget.levelNumber);
        }
      } else if (!next.isSolved && (previous?.isSolved ?? false)) {
        _celebrationController.reset();
      } else if (next.moveEpoch != previous?.moveEpoch &&
          next.justPlacedIndices.isNotEmpty) {
        if (next.justPlacedIndices.length >= 2) {
          HapticFeedback.heavyImpact();
        } else {
          HapticFeedback.mediumImpact();
        }
      }
    });

    final isBoss = JigsawEngine.isBossLevel(widget.levelNumber);
    final isFinalStretch = !state.isSolved &&
        state.wrongTilesCount > 0 &&
        state.wrongTilesCount <= 3;

    return PopScope(
      canPop: state.isSolved,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldLeave = await _showLeaveConfirmation(context);
        if (shouldLeave == true && context.mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leadingWidth: 70,
          leading: Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Center(
              child: TangibleIconButton(
                icon: Icons.arrow_back_rounded,
                onPressed: () => Navigator.maybePop(context),
              ),
            ),
          ),
        title: TangibleBadge(
          color: PastelPalette.surface,
          bevelColor: PastelPalette.neutralBevel,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isBoss) ...[
                Icon(Icons.star_rounded, color: PastelPalette.peachText, size: 18),
                const SizedBox(width: 4),
              ],
              Text(
                widget.isRandom
                    ? 'Random'
                    : (isBoss ? 'Boss ${widget.levelNumber}' : 'Level ${widget.levelNumber}'),
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  color: PastelPalette.textDark,
                ),
              ),
            ],
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: TangibleIconButton(
                icon: Icons.refresh_rounded,
                color: PastelPalette.peach,
                bevelColor: PastelPalette.peachBevel,
                iconColor: PastelPalette.peachText,
                onPressed: () {
                  HapticFeedback.lightImpact();
                  notifier.restartLevel();
                },
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
              child: Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: SizedBox(
                        height: 8,
                        child: Stack(
                          children: [
                            Container(color: PastelPalette.neutralBevel.withValues(alpha: 0.45)),
                            AnimatedFractionallySizedBox(
                              duration: const Duration(milliseconds: 240),
                              curve: Curves.easeOutCubic,
                              alignment: Alignment.centerLeft,
                              widthFactor: state.currentTiles.isEmpty
                                  ? 0
                                  : state.correctTilesCount / state.currentTiles.length,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: state.isSolved
                                      ? PastelPalette.mint
                                      : isFinalStretch
                                          ? PastelPalette.peach
                                          : PastelPalette.mintBevel,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    isFinalStretch
                        ? '${state.wrongTilesCount} left!'
                        : '${state.correctTilesCount}/${state.currentTiles.length}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: state.isSolved
                          ? PastelPalette.mintText
                          : isFinalStretch
                              ? PastelPalette.peachText
                              : PastelPalette.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final boardSize = math.min(constraints.maxWidth, constraints.maxHeight);
                      final n = state.level.size;

                      return TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 1.0, end: state.isSolved ? 0.0 : 1.0),
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        builder: (context, spacing, _) {
                          final tileSize = (boardSize - ((n - 1) * spacing)) / n;
                          return SizedBox(
                            width: boardSize,
                            height: boardSize,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                GridView.builder(
                                  physics: const NeverScrollableScrollPhysics(),
                                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: n,
                                    crossAxisSpacing: spacing,
                                    mainAxisSpacing: spacing,
                                  ),
                                  itemCount: n * n,
                                  itemBuilder: (context, index) {
                                    final pieceIndex = state.currentTiles[index];
                                    final isSelected = state.selectedIndex == index;
                                    final isLockedCorrect = !state.isSolved && pieceIndex == index;
                                    final isJustPlaced = !state.isSolved &&
                                        state.justPlacedIndices.contains(index);
                                    final highlightFinal = isFinalStretch &&
                                        !isLockedCorrect &&
                                        !isSelected;

                                    Widget buildContent(double popScale, double flashStrength) {
                                      final tileWidget = _buildTilePiece(
                                        pieceIndex: pieceIndex,
                                        n: n,
                                        boardSize: boardSize,
                                        tileSize: tileSize,
                                        spacing: spacing,
                                        imagePath: state.level.imagePath,
                                        isSelected: isSelected,
                                        isLockedCorrect: isLockedCorrect,
                                        isFinalStretch: highlightFinal,
                                        flashStrength: flashStrength,
                                      );

                                      return GestureDetector(
                                        onTap: () {
                                          HapticFeedback.lightImpact();
                                          notifier.selectTile(index);
                                        },
                                        child: AnimatedScale(
                                          scale: isSelected ? 1.05 : popScale,
                                          duration: const Duration(milliseconds: 140),
                                          curve: Curves.easeOutBack,
                                          child: AnimatedContainer(
                                            duration: const Duration(milliseconds: 140),
                                            curve: Curves.easeOutBack,
                                            transform: Matrix4.translationValues(
                                              0,
                                              isSelected ? -3.0 : 0.0,
                                              0,
                                            ),
                                            child: tileWidget,
                                          ),
                                        ),
                                      );
                                    }

                                    final animatedTile = isJustPlaced
                                        ? TweenAnimationBuilder<double>(
                                            key: ValueKey('pop_${index}_${state.moveEpoch}'),
                                            tween: Tween<double>(begin: 0.0, end: 1.0),
                                            duration: const Duration(milliseconds: 340),
                                            curve: Curves.easeOut,
                                            builder: (context, t, _) {
                                              final peak = state.streak >= 2 ? 0.14 : 0.10;
                                              final pop = 1.0 + math.sin(t * math.pi) * peak;
                                              final flash = (1.0 - t).clamp(0.0, 1.0);
                                              return buildContent(pop, flash);
                                            },
                                          )
                                        : buildContent(1.0, 0.0);

                                    if (state.isSolved) {
                                      final maxDiag = math.max(1, (n - 1) * 2);
                                      final diag = (index % n) + (index ~/ n);
                                      final start = (diag / maxDiag) * 0.35;
                                      return RepaintBoundary(
                                        child: AnimatedBuilder(
                                          animation: _celebrationController,
                                          builder: (context, _) {
                                            final raw = (_celebrationController.value - start) / 0.28;
                                            final localT = raw.clamp(0.0, 1.0);
                                            final wave = math.sin(localT * math.pi);
                                            return Transform.scale(
                                              scale: 1.0 + wave * 0.08,
                                              child: buildContent(1.0, wave * 0.35),
                                            );
                                          },
                                        ),
                                      );
                                    }

                                    return RepaintBoundary(
                                      child: DragTarget<int>(
                                        onWillAcceptWithDetails: (details) => details.data != index,
                                        onAcceptWithDetails: (details) {
                                          HapticFeedback.mediumImpact();
                                          notifier.swapTiles(details.data, index);
                                        },
                                        builder: (context, candidateData, rejectedData) {
                                          final isHovered = candidateData.isNotEmpty;
                                          return Draggable<int>(
                                            data: index,
                                            feedback: Material(
                                              color: Colors.transparent,
                                              child: Transform.scale(
                                                scale: 1.06,
                                                child: _buildTilePiece(
                                                  pieceIndex: pieceIndex,
                                                  n: n,
                                                  boardSize: boardSize,
                                                  tileSize: tileSize,
                                                  spacing: spacing,
                                                  imagePath: state.level.imagePath,
                                                  isSelected: true,
                                                ),
                                              ),
                                            ),
                                            childWhenDragging: Opacity(
                                              opacity: 0.25,
                                              child: _buildTilePiece(
                                                pieceIndex: pieceIndex,
                                                n: n,
                                                boardSize: boardSize,
                                                tileSize: tileSize,
                                                spacing: spacing,
                                                imagePath: state.level.imagePath,
                                              ),
                                            ),
                                            child: isHovered
                                                ? Container(
                                                    decoration: BoxDecoration(
                                                      border: Border.all(
                                                        color: PastelPalette.lavenderBevel,
                                                        width: 2.0,
                                                      ),
                                                    ),
                                                    child: animatedTile,
                                                  )
                                                : animatedTile,
                                          );
                                        },
                                      ),
                                    );
                                  },
                                ),
                                if (!state.isSolved)
                                  for (final placedIdx in state.justPlacedIndices)
                                    Positioned(
                                      key: ValueKey('combo_${placedIdx}_${state.moveEpoch}'),
                                      left: (placedIdx % n) * (tileSize + spacing),
                                      top: (placedIdx ~/ n) * (tileSize + spacing),
                                      width: tileSize,
                                      height: tileSize,
                                      child: IgnorePointer(
                                        child: TweenAnimationBuilder<double>(
                                          tween: Tween<double>(begin: 0.0, end: 1.0),
                                          duration: const Duration(milliseconds: 580),
                                          curve: Curves.easeOutCubic,
                                          builder: (context, t, _) {
                                            final opacity = t < 0.7
                                                ? 1.0
                                                : ((1.0 - t) / 0.3).clamp(0.0, 1.0);
                                            final dy = -22.0 * t;
                                            final label = state.justPlacedIndices.length >= 2
                                                ? '2x!'
                                                : state.streak >= 2
                                                    ? '${state.streak}x!'
                                                    : '+1';
                                            return Transform.translate(
                                              offset: Offset(0, dy),
                                              child: Opacity(
                                                opacity: opacity,
                                                child: Center(
                                                  child: Container(
                                                    padding: const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 3,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: state.justPlacedIndices.length >= 2 ||
                                                              state.streak >= 2
                                                          ? PastelPalette.butter
                                                          : PastelPalette.mint,
                                                      borderRadius: BorderRadius.circular(10),
                                                      boxShadow: [
                                                        BoxShadow(
                                                          color: Colors.black.withValues(alpha: 0.14),
                                                          offset: const Offset(0, 2),
                                                          blurRadius: 3,
                                                        ),
                                                      ],
                                                    ),
                                                    child: Text(
                                                      label,
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        fontWeight: FontWeight.w900,
                                                        color: state.justPlacedIndices.length >= 2 ||
                                                                state.streak >= 2
                                                            ? PastelPalette.butterText
                                                            : PastelPalette.mintText,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                Positioned(
                                  top: -14,
                                  left: 0,
                                  right: 0,
                                  child: IgnorePointer(
                                    child: Center(
                                      child: AnimatedSwitcher(
                                        duration: const Duration(milliseconds: 200),
                                        transitionBuilder: (child, animation) => ScaleTransition(
                                          scale: CurvedAnimation(
                                            parent: animation,
                                            curve: Curves.easeOutBack,
                                          ),
                                          child: FadeTransition(opacity: animation, child: child),
                                        ),
                                        child: state.streak >= 2 && !state.isSolved
                                            ? TangibleBadge(
                                                key: ValueKey('streak_${state.streak}'),
                                                color: PastelPalette.butter,
                                                bevelColor: PastelPalette.butterBevel,
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 4,
                                                ),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      Icons.local_fire_department_rounded,
                                                      color: PastelPalette.butterText,
                                                      size: 16,
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Text(
                                                      '${state.streak}x Streak!',
                                                      style: TextStyle(
                                                        fontSize: 13,
                                                        fontWeight: FontWeight.w900,
                                                        color: PastelPalette.butterText,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              )
                                            : const SizedBox.shrink(),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned.fill(
                                  child: IgnorePointer(
                                    child: AnimatedBuilder(
                                      animation: _celebrationController,
                                      builder: (context, _) {
                                        if (_celebrationController.value == 0.0) {
                                          return const SizedBox.shrink();
                                        }
                                        return CustomPaint(
                                          painter: _BoardCelebrationPainter(
                                            progress: _celebrationController.value,
                                            colors: [
                                              PastelPalette.mint,
                                              PastelPalette.peach,
                                              PastelPalette.lavender,
                                              PastelPalette.butter,
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                switchInCurve: Curves.easeOutCubic,
                child: state.isSolved
                    ? Column(
                        key: const ValueKey('solved_actions'),
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.celebration_rounded, color: PastelPalette.peach, size: 22),
                            const SizedBox(width: 8),
                            Text(
                              widget.isRandom ? 'Puzzle Solved!' : 'Level Complete!',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: PastelPalette.textDark,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Solved in ${state.moves} ${state.moves == 1 ? 'move' : 'moves'}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: PastelPalette.textMuted,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TangibleButton(
                          height: 48,
                          color: PastelPalette.mint,
                          bevelColor: PastelPalette.mintBevel,
                          onPressed: () {
                            if (widget.isRandom) {
                              ref.read(jigsawViewModelProvider.notifier).newGame();
                            } else {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => JigsawScreen(
                                    levelNumber: widget.levelNumber + 1,
                                  ),
                                ),
                              );
                            }
                          },
                          child: Text(
                            widget.isRandom ? 'New Puzzle' : 'Next Level',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: PastelPalette.mintText,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TangibleButton(
                          height: 48,
                          color: PastelPalette.lavender,
                          bevelColor: PastelPalette.lavenderBevel,
                          onPressed: () => Navigator.pop(context),
                          child: Text(
                            'Home',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: PastelPalette.lavenderText,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TangibleButton(
                          height: 48,
                          color: PastelPalette.peach,
                          bevelColor: PastelPalette.peachBevel,
                          onPressed: () async {
                            final Uri url = Uri.parse('https://ko-fi.com/sidhant947');
                            await launchUrl(url, mode: LaunchMode.externalApplication);
                          },
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Buy me a coffee',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: PastelPalette.peachText,
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  : Row(
                      key: const ValueKey('active_actions'),
                      children: [
                        Expanded(
                          child: TangibleButton(
                            height: 52,
                            color: PastelPalette.lavender,
                            bevelColor: PastelPalette.lavenderBevel,
                            onPressed: notifier.canUndo
                                ? () {
                                    HapticFeedback.lightImpact();
                                    notifier.undo();
                                  }
                                : null,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.undo_rounded,
                                  color: notifier.canUndo
                                      ? PastelPalette.lavenderText
                                      : PastelPalette.lockedText,
                                  size: 22,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Undo',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                    color: notifier.canUndo
                                        ? PastelPalette.lavenderText
                                        : PastelPalette.lockedText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (ref.watch(hintHelperProvider)) ...[
                          const SizedBox(width: 12),
                          Expanded(
                            child: TangibleButton(
                              height: 52,
                              color: PastelPalette.butter,
                              bevelColor: PastelPalette.butterBevel,
                              onPressed: !state.isSolved
                                  ? () {
                                      HapticFeedback.mediumImpact();
                                      notifier.useHint();
                                    }
                                  : null,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.lightbulb_rounded,
                                    color: !state.isSolved
                                        ? PastelPalette.butterText
                                        : PastelPalette.lockedText,
                                    size: 22,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Hint',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900,
                                      color: !state.isSolved
                                          ? PastelPalette.butterText
                                          : PastelPalette.lockedText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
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

class _BoardCelebrationPainter extends CustomPainter {
  final double progress;
  final List<Color> colors;

  _BoardCelebrationPainter({
    required this.progress,
    required this.colors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.0 || progress >= 1.0) return;

    if (progress < 0.5) {
      final t = Curves.easeInOut.transform(progress / 0.5);
      final sweepCenter = -size.width * 0.4 + (size.width * 2.2) * t;
      final shimmerPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: 0.42 * (1.0 - t * 0.4)),
            Colors.white.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(
          Rect.fromLTWH(sweepCenter - size.width * 0.35, 0, size.width * 0.7, size.height),
        );
      canvas.save();
      canvas.clipRect(Offset.zero & size);
      canvas.drawRect(Offset.zero & size, shimmerPaint);
      canvas.restore();
    }

    final origin = Offset(size.width / 2, size.height / 2);
    final rng = math.Random(42);
    const count = 28;
    final fade = (1.0 - Curves.easeIn.transform(progress)).clamp(0.0, 1.0);

    for (int i = 0; i < count; i++) {
      final angle = (i / count) * math.pi * 2 + (rng.nextDouble() - 0.5) * 0.35;
      final speed = size.width * (0.35 + rng.nextDouble() * 0.45);
      final gravity = size.height * 0.45 * progress * progress;
      final x = origin.dx + math.cos(angle) * speed * Curves.easeOut.transform(progress);
      final y = origin.dy + math.sin(angle) * speed * Curves.easeOut.transform(progress) + gravity;

      final color = colors[i % colors.length].withValues(alpha: fade);
      final paint = Paint()..color = color;
      final w = 6.0 + rng.nextDouble() * 5.0;
      final h = 4.0 + rng.nextDouble() * 4.0;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle + progress * (4 + (i % 3) * 2));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: w, height: h),
          const Radius.circular(1.5),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _BoardCelebrationPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
