import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'news_card.dart';
import '../models/database_article.dart';
import '../utils/app_theme.dart';

class AnimatedNewsCard extends StatefulWidget {
  final DatabaseArticle article;
  final VoidCallback? onTap;
  final int index;
  final bool isInitiallyVisible;

  const AnimatedNewsCard({
    super.key,
    required this.article,
    this.onTap,
    this.index = 0,
    this.isInitiallyVisible = false,
  });

  @override
  State<AnimatedNewsCard> createState() => _AnimatedNewsCardState();
}

class _AnimatedNewsCardState extends State<AnimatedNewsCard>
    with TickerProviderStateMixin {
  late AnimationController _slideController;
  late AnimationController _fadeController;
  late AnimationController _scaleController;

  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  bool _isHovered = false;

  @override
  void initState() {
    super.initState();

    // 初始化动画控制器
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    // 创建滑动动画（从右侧滑入）
    _slideAnimation = Tween<Offset>(
      begin: const Offset(1.0, 0.0), // 从右侧开始
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic, // 使用更平滑的曲线
    ));

    // 创建淡入动画
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: const Interval(0.2, 1.0, curve: Curves.easeOut), // 延迟开始淡入
    ));

    // 创建缩放动画
    _scaleAnimation = Tween<double>(
      begin: 0.95,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _scaleController,
      curve: Curves.elasticOut, // 使用弹性效果
    ));

    // 开始动画
    _startAnimations();
  }

  void _startAnimations() async {
    if (widget.isInitiallyVisible) {
      // 如果已经可见，直接设置为最终状态
      _slideController.value = 1.0;
      _fadeController.value = 1.0;
      _scaleController.value = 1.0;
    } else {
      // 根据索引添加延迟，创建错落有致的效果
      final delay = Duration(milliseconds: widget.index * 100);

      Future.delayed(delay, () {
        if (mounted) {
          // 同时开始滑动和缩放动画
          _slideController.forward();
          _scaleController.forward();

          // 稍后开始淡入动画
          Future.delayed(const Duration(milliseconds: 100), () {
            if (mounted) {
              _fadeController.forward();
            }
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _slideController.dispose();
    _fadeController.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  void _onHoverChanged(bool isHovered) {
    setState(() {
      _isHovered = isHovered;
    });

    if (isHovered) {
      HapticFeedback.lightImpact(); // 轻微的触觉反馈
      _scaleController.forward();
    } else {
      _scaleController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_slideController, _fadeController, _scaleController]),
      builder: (context, child) {
        return Transform.translate(
          offset: _slideAnimation.value * MediaQuery.of(context).size.width,
          child: Opacity(
            opacity: _fadeAnimation.value,
            child: Transform.scale(
              scale: _scaleAnimation.value * (_isHovered ? 1.02 : 1.0),
              child: MouseRegion(
                onEnter: (_) => _onHoverChanged(true),
                onExit: (_) => _onHoverChanged(false),
                child: child,
              ),
            ),
          ),
        );
      },
      child: NewsCard(
        article: widget.article,
        onTap: widget.onTap,
      ),
    );
  }
}

/// 新闻列表动画包装器
class AnimatedNewsList extends StatefulWidget {
  final List<DatabaseArticle> articles;
  final Function(DatabaseArticle)? onArticleTap;
  final bool isLoading;
  final String? error;

  const AnimatedNewsList({
    super.key,
    required this.articles,
    this.onArticleTap,
    this.isLoading = false,
    this.error,
  });

  @override
  State<AnimatedNewsList> createState() => _AnimatedNewsListState();
}

class _AnimatedNewsListState extends State<AnimatedNewsList>
    with AutomaticKeepAliveClientMixin {
  final GlobalKey<AnimatedListState> _listKey = GlobalKey();
  List<DatabaseArticle> _previousArticles = [];

  @override
  bool get wantKeepAlive => true;

  @override
  void didUpdateWidget(AnimatedNewsList oldWidget) {
    super.didUpdateWidget(oldWidget);

    // 检测文章列表变化
    if (widget.articles != oldWidget.articles) {
      _handleArticlesChange();
    }
  }

  void _handleArticlesChange() {
    final currentArticles = widget.articles;
    final previousArticles = _previousArticles;

    // 这里可以添加更复杂的列表变化动画逻辑
    // 比如检测新增、删除、移动的文章

    _previousArticles = List.from(currentArticles);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (widget.isLoading) {
      return _buildLoadingState();
    }

    if (widget.error != null) {
      return _buildErrorState();
    }

    if (widget.articles.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      itemCount: widget.articles.length,
      itemBuilder: (context, index) {
        final article = widget.articles[index];

        return AnimatedNewsCard(
          article: article,
          index: index,
          onTap: () => widget.onArticleTap?.call(article),
          isInitiallyVisible: false, // 新文章需要动画
        );
      },
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
            strokeWidth: 3,
          ),
          const SizedBox(height: AppTheme.spacingMd),
          Text(
            '加载中...',
            style: GoogleFonts.inter(
              fontSize: 16,
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: AppTheme.errorColor,
          ),
          const SizedBox(height: AppTheme.spacingMd),
          Text(
            widget.error ?? '出现错误',
            style: GoogleFonts.inter(
              fontSize: 16,
              color: AppTheme.errorColor,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppTheme.spacingLg),
          ElevatedButton.icon(
            onPressed: () {
              // 可以添加重试逻辑
            },
            icon: const Icon(Icons.refresh),
            label: const Text('重试'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacingLg,
                vertical: AppTheme.spacingSm,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.article_outlined,
            size: 64,
            color: AppTheme.textTertiary,
          ),
          const SizedBox(height: AppTheme.spacingMd),
          Text(
            '暂无新闻',
            style: GoogleFonts.inter(
              fontSize: 18,
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppTheme.spacingSm),
          Text(
            '下拉刷新获取最新内容',
            style: GoogleFonts.inter(
              fontSize: 14,
              color: AppTheme.textTertiary,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}