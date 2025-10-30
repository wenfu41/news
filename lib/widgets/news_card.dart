import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:news/models/database_article.dart';
import 'package:news/utils/app_theme.dart';
import 'package:news/utils/image_loader.dart';
import 'package:news/screens/news_detail_screen.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:news/providers/news_provider.dart';

class NewsCard extends ConsumerStatefulWidget {
  final DatabaseArticle article;
  final VoidCallback? onTap;

  const NewsCard({
    super.key,
    required this.article,
    this.onTap,
  });

  @override
  ConsumerState<NewsCard> createState() => _NewsCardState();
}

class _NewsCardState extends ConsumerState<NewsCard>
    with TickerProviderStateMixin {
  late AnimationController _bookmarkController;
  late Animation<double> _bookmarkScaleAnimation;
  late Animation<double> _bookmarkRotationAnimation;
  late Animation<double> _bookmarkPulseAnimation;

  @override
  void initState() {
    super.initState();

    // 初始化收藏动画控制器
    _bookmarkController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    // 创建缩放动画
    _bookmarkScaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.3,
    ).animate(CurvedAnimation(
      parent: _bookmarkController,
      curve: const Interval(0.0, 0.3, curve: Curves.easeOut),
    ));

    // 创建旋转动画
    _bookmarkRotationAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _bookmarkController,
      curve: const Interval(0.1, 0.5, curve: Curves.easeInOut),
    ));

    // 创建脉冲动画
    _bookmarkPulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.1,
    ).animate(CurvedAnimation(
      parent: _bookmarkController,
      curve: const Interval(0.4, 0.8, curve: Curves.easeOut),
    ));
  }

  @override
  void dispose() {
    _bookmarkController.dispose();
    super.dispose();
  }

  void _playBookmarkAnimation() {
    _bookmarkController.forward().then((_) {
      _bookmarkController.reverse();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // 播放收藏动画（当收藏状态改变时）
    ref.listen(newsControllerProvider.select((state) => state.articles),
      (previous, next) {
      if (previous != null) {
        final previousArticle = previous.firstWhere(
          (a) => a.id == widget.article.id,
          orElse: () => widget.article,
        );
        final currentArticle = next.firstWhere(
          (a) => a.id == widget.article.id,
          orElse: () => widget.article,
        );

        if (previousArticle.isBookmarked != currentArticle.isBookmarked) {
          _playBookmarkAnimation();
        }
      }
    });

    return Card(
      elevation: isDark ? 6 : 4,
      shadowColor: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: isDark ? AppTheme.cardShadowDark : AppTheme.cardShadow,
          gradient: isDark ? null : AppTheme.cardGradient,
          border: widget.article.isBookmarked
              ? Border.all(color: AppTheme.bookmarkedColor.withOpacity(0.3), width: 1)
              : null,
        ),
        child: InkWell(
          onTap: widget.onTap ?? () => _showNewsDetail(context),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: EdgeInsets.zero,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 左侧阅读状态指示条
                Container(
                  width: 4,
                  height: 180, // 与卡片高度匹配
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(16),
                      bottomLeft: Radius.circular(16),
                    ),
                    color: _getReadingStatusColor(),
                  ),
                ),
                // 主要内容区域
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 头部：来源和时间
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                widget.article.sourceName,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.primaryColor,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              _formatTime(widget.article.publishedAt),
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: theme.colorScheme.onSurface.withOpacity(0.6),
                              ),
                            ),
                            // 收藏图标
                            AnimatedBuilder(
                              animation: _bookmarkController,
                              builder: (context, child) {
                                return Transform.scale(
                                  scale: _bookmarkScaleAnimation.value *
                                        (_bookmarkPulseAnimation.value * 0.9 + 0.1),
                                  child: Transform.rotate(
                                    angle: _bookmarkRotationAnimation.value * 0.2,
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 300),
                                      decoration: BoxDecoration(
                                        color: widget.article.isBookmarked
                                            ? AppTheme.bookmarkedColor.withOpacity(0.1)
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: IconButton(
                                        onPressed: () async {
                                          await ref.read(newsControllerProvider.notifier).toggleBookmark(widget.article.id!);
                                          // 动画已经在ref.listen中触发
                                        },
                                        icon: Icon(
                                          widget.article.isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                                          color: widget.article.isBookmarked
                                              ? AppTheme.bookmarkedColor
                                              : AppTheme.warningColor.withValues(alpha: 0.7),
                                          size: 20,
                                        ),
                                        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                        padding: EdgeInsets.zero,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // 标题
                        Text(
                          widget.article.title,
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                            height: 1.4,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),

                        // 描述
                        if (widget.article.description != null && widget.article.description!.isNotEmpty) ...[
                          Text(
                            widget.article.description!,
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              color: theme.colorScheme.onSurface.withOpacity(0.7),
                              height: 1.5,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 12),
                        ],

                        // 图片
                        if (widget.article.imageUrl != null && widget.article.imageUrl!.isNotEmpty) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: ImageLoader.loadCachedImage(
                              context: context,
                              imageUrl: ImageLoader.fixImageUrl(widget.article.imageUrl!)!,
                              height: 120, // 稍微减小图片高度
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],

                        // 底部操作栏
                        Row(
                          children: [
                            // 作者信息
                            if (widget.article.author != null && widget.article.author!.isNotEmpty) ...[
                              Icon(
                                Icons.person_outline,
                                size: 16,
                                color: theme.colorScheme.onSurface.withOpacity(0.5),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  widget.article.author!,
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 12),
                            ],

                            // 分享按钮
                            IconButton(
                              onPressed: () => _shareArticle(context),
                              icon: Icon(
                                Icons.share_outlined,
                                size: 18,
                                color: AppTheme.accentColor,
                              ),
                              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                              padding: EdgeInsets.zero,
                              tooltip: '分享文章',
                            ),

                            // 查看原文按钮
                            IconButton(
                              onPressed: () => _openOriginalArticle(context, ref),
                              icon: Icon(
                                Icons.open_in_new,
                                size: 18,
                                color: AppTheme.accentColor,
                              ),
                              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                              padding: EdgeInsets.zero,
                              tooltip: '查看原文',
                            ),
                          ],
                        ),

                        // 分隔线
                        const SizedBox(height: 8),
                        Divider(
                          height: 1,
                          color: theme.colorScheme.onSurface.withOpacity(0.1),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // 获取阅读状态颜色
  Color _getReadingStatusColor() {
    if (widget.article.isBookmarked) {
      return AppTheme.bookmarkedColor;
    }
    if (widget.article.isRead) {
      return AppTheme.readColor;
    }
    return AppTheme.unreadColor;
  }

  // 格式化时间显示
  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 0) {
      return '${difference.inDays}天前';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}小时前';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}分钟前';
    } else {
      return '刚刚';
    }
  }

  // 显示新闻详情
  void _showNewsDetail(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => NewsDetailScreen(article: widget.article),
    );
  }

  // 分享文章
  void _shareArticle(BuildContext context) async {
    try {
      final result = await Share.share(
        '${widget.article.title}\n\n${widget.article.description ?? ''}\n\n来源：${widget.article.sourceName}\n\n阅读全文：${widget.article.url}',
        subject: widget.article.title,
      );

      if (result.status == ShareResultStatus.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('分享成功')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('分享失败')),
      );
    }
  }

  // 打开原文链接
  void _openOriginalArticle(BuildContext context, WidgetRef ref) async {
    debugPrint('🔗 点击查看原文: ${widget.article.url}');

    try {
      final uri = Uri.parse(widget.article.url);
      debugPrint('🌐 解析URI: $uri');

      final canLaunch = await canLaunchUrl(uri);
      debugPrint('📱 canLaunchUrl结果: $canLaunch');

      if (canLaunch) {
        debugPrint('🚀 尝试启动外部应用打开URL...');
        final launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        debugPrint('✅ launchUrl结果: $launched');

        // 标记文章为已读
        if (!widget.article.isRead) {
          debugPrint('📖 标记文章为已读: ${widget.article.id}');
          await ref.read(newsControllerProvider.notifier).markAsRead(widget.article.id!);
        }

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('正在打开浏览器...')),
          );
        }
      } else {
        debugPrint('❌ 无法启动URL: $uri');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('无法打开链接，请检查URL是否有效')),
          );
        }
      }
    } catch (e) {
      debugPrint('💥 打开链接时发生异常: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('打开链接失败: $e')),
        );
      }
    }
  }
}