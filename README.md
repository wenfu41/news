# AI News Hub 🤖

一个高质量的Flutter技术新闻聚合应用，具有现代化设计和流畅的用户体验。

## ✨ 特性

- 🌟 **现代化设计**: 采用Material Design 3设计语言，支持深色/浅色主题切换
- 📱 **响应式界面**: 适配各种屏幕尺寸，提供一致的用户体验
- 🔍 **智能搜索**: 支持关键词搜索新闻内容
- 📖 **离线阅读**: 本地SQLite数据库缓存，支持离线浏览
- 💾 **收藏功能**: 一键收藏感兴趣的新闻文章
- 📤 **分享功能**: 轻松分享文章到各种社交平台
- 🔄 **实时更新**: 自动获取最新的技术新闻
- 🎯 **技术分类**: 专注于AI、区块链、云计算等技术领域
- 🚀 **高性能**: 图片缓存、懒加载等性能优化

## 🛠 技术栈

- **框架**: Flutter 3.9.2+
- **语言**: Dart 3.9+
- **状态管理**: Riverpod 2.6+
- **数据库**: SQLite (sqflite)
- **网络请求**: HTTP + Retrofit
- **图片缓存**: cached_network_image
- **字体**: Google Fonts (Inter)
- **环境配置**: flutter_dotenv
- **分享**: share_plus
- **外部链接**: url_launcher

## 🔧 更新日志

### 2025-01-28 - 图片加载证书验证问题修复

**问题修复:**
- ✅ 解决了HTTPS证书验证失败导致的图片加载问题
- ✅ 全局配置HTTP客户端，忽略无效或过期的SSL证书
- ✅ 改进了错误处理机制，提供更友好的错误提示
- ✅ 优化了图片缓存策略，提升加载性能

**技术细节:**
```dart
// 在main.dart中添加全局HTTP覆盖
HttpOverrides.global = MyHttpOverrides();

class MyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback = (X509Certificate cert, String host, int port) => true;
  }
}
```

**测试建议:**
1. 启动应用后点击右下角浮动按钮进入图片测试界面
2. 测试各种图片源的加载效果
3. 验证之前无法加载的图片现在可以正常显示

## 🚀 快速开始

### 环境要求

- Flutter SDK 3.9.2+
- Dart SDK 3.9+
- Android Studio / VS Code
- Android SDK (Android开发)
- Xcode (iOS开发，仅macOS)

### 安装步骤

1. **克隆项目**
   ```bash
   git clone <repository-url>
   cd news
   ```

2. **安装依赖**
   ```bash
   flutter pub get
   ```

3. **配置环境变量**

   创建 `.env` 文件（项目根目录）：
   ```env
   # NewsAPI Configuration
   NEWS_API_KEY=your_news_api_key_here
   NEWS_API_BASE_URL=https://newsapi.org/v2

   # App Configuration
   APP_NAME=AI News Hub
   APP_VERSION=1.0.0
   ```

   > 获取免费API密钥：[NewsAPI.org](https://newsapi.org/)

4. **运行代码生成**
   ```bash
   flutter packages pub run build_runner build
   ```

5. **运行应用**
   ```bash
   flutter run
   ```

## 📁 项目结构

```
lib/
├── main.dart                 # 应用入口
├── models/                   # 数据模型
│   ├── article.dart          # 文章模型
│   ├── source.dart           # 新闻源模型
│   ├── news_response.dart    # API响应模型
│   └── database_article.dart # 数据库文章模型
├── services/                 # 服务层
│   ├── news_api_service.dart # 新闻API服务
│   └── env_service.dart      # 环境变量服务
├── data/                     # 数据层
│   ├── article_repository.dart # 文章仓库
│   └── database_helper.dart    # 数据库帮助类
├── providers/                # 状态管理
│   └── news_provider.dart    # 新闻状态提供者
├── screens/                  # 页面
│   ├── home_screen.dart      # 主页
│   └── news_detail_screen.dart # 新闻详情页
├── widgets/                  # 组件
│   ├── news_card.dart        # 新闻卡片
│   └── loading_widget.dart   # 加载组件
├── utils/                    # 工具类
│   ├── app_theme.dart        # 主题配置
│   └── api_exception.dart    # API异常处理
└── data/                     # 数据
    └── mock_data.dart        # 假数据
```

## 🎨 设计理念

### 主题系统
- **浅色主题**: 清新现代的界面风格
- **深色主题**: 护眼的夜间模式
- **自适应主题**: 根据系统设置自动切换

### 组件设计
- **Material Design 3**: 遵循最新的Material Design规范
- **自定义阴影**: 精心设计的阴影效果
- **流畅动画**: 60fps的流畅交互体验

## 🔧 配置说明

### API配置
应用使用NewsAPI.org作为新闻数据源：

```env
# 环境变量配置
NEWS_API_KEY=e445eef60ead405a9091ad10d05b2daf
NEWS_API_BASE_URL=https://newsapi.org/v2
```

### 数据库配置
- **本地缓存**: SQLite数据库
- **缓存策略**: 30天自动清理
- **索引优化**: 高效的查询性能

## 📱 功能特性

### 新闻浏览
- **技术新闻**: 专注AI、区块链、云计算等技术领域
- **实时更新**: 定期获取最新新闻
- **分类筛选**: 支持按来源和类型筛选

### 交互功能
- **下拉刷新**: 手动刷新最新新闻
- **无限滚动**: 自动加载更多内容
- **搜索功能**: 关键词搜索新闻
- **收藏管理**: 一键收藏/取消收藏

### 分享功能
- **系统分享**: 调用系统分享功能
- **多平台支持**: 支持各种社交平台
- **格式化分享**: 自动格式化分享内容

### 原文阅读
- **浏览器打开**: 使用默认浏览器打开原文
- **外部链接**: 安全的外部链接跳转
- **错误处理**: 完善的错误处理机制

## 🧪 测试

### 运行测试
```bash
# 运行单元测试
flutter test

# 运行集成测试
flutter test integration_test/

# 生成测试覆盖率报告
flutter test --coverage
```

### 测试策略
- **单元测试**: 核心业务逻辑测试
- **Widget测试**: UI组件测试
- **集成测试**: 端到端功能测试

## 📦 构建发布

### Android
```bash
# 生成APK
flutter build apk --release

# 生成App Bundle (推荐)
flutter build appbundle --release
```

### iOS
```bash
# 构建iOS应用
flutter build ios --release
```

## 🤝 贡献指南

欢迎提交Issue和Pull Request来改进这个项目！

### 开发规范
- 遵循Dart官方代码规范
- 使用`flutter analyze`检查代码质量
- 提交前运行`flutter test`确保测试通过
- 编写清晰的提交信息

### 分支策略
- `main`: 主分支，稳定版本
- `develop`: 开发分支
- `feature/*`: 功能分支
- `hotfix/*`: 热修复分支

## 📄 许可证

本项目采用MIT许可证。

## 🙏 致谢

- [NewsAPI.org](https://newsapi.org/) - 提供新闻数据源
- [Flutter](https://flutter.dev/) - 跨平台移动开发框架
- [Riverpod](https://riverpod.dev/) - 现代化状态管理
- [Material Design](https://m3.material.io/) - 设计系统

## 📞 联系方式

如果您有任何问题或建议，欢迎通过以下方式联系：

- 📧 Email: [your-email@example.com]
- 🐛 Issues: [GitHub Issues](https://github.com/your-username/news/issues)
- 📱 讨论: [GitHub Discussions](https://github.com/your-username/news/discussions)

---

<div align="center">
  <p>使用 ❤️ 和 Flutter 制作</p>
  <p>© 2024 AI News Hub. All rights reserved.</p>
</div>