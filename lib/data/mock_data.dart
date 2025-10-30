import '../models/article.dart';
import '../models/source.dart';

class MockData {
  static List<Article> getMockArticles() {
    return [
      Article(
        source: const Source(
          id: 'techcrunch',
          name: 'TechCrunch',
        ),
        author: 'Sarah Chen',
        title: 'GPT-5即将发布：OpenAI确认新一代语言模型将具备多模态能力',
        description: '据内部消息透露，OpenAI的GPT-5将集成图像、视频和音频处理能力，标志着人工智能在理解复杂多媒体内容方面的重大突破。',
        url: 'https://www.openai.com/blog/chatgpt',
        urlToImage: 'https://images.unsplash.com/photo-1677442136019-21780ecad995?w=800',
        publishedAt: DateTime.now().subtract(const Duration(hours: 2)),
        content: 'OpenAI即将发布备受期待的GPT-5语言模型，这一版本将具备前所未有的多模态能力...',
      ),
      Article(
        source: const Source(
          id: 'wired',
          name: 'Wired',
        ),
        author: 'Michael Zhang',
        title: '苹果Vision Pro 2曝光：更轻便的设计，价格降低40%',
        description: '供应链消息显示，苹果正在准备第二代Vision Pro头显，重量将减少35%，价格降至1999美元。',
        url: 'https://www.apple.com/vision-pro/',
        urlToImage: 'https://images.unsplash.com/photo-1592478411213-6153e4ebc07d?w=800',
        publishedAt: DateTime.now().subtract(const Duration(hours: 4)),
        content: '据可靠供应链消息，苹果公司正在加紧研发第二代Vision Pro混合现实头显...',
      ),
      Article(
        source: const Source(
          id: 'the-verge',
          name: 'The Verge',
        ),
        author: 'Lisa Wang',
        title: '特斯拉发布全自动驾驶FSD V12版本：纯视觉方案的胜利',
        description: '埃隆·马斯克宣布FSD V12正式推送，采用端到端神经网络，不再依赖高精地图，在美国和加拿大全面开放。',
        url: 'https://www.tesla.com/autopilot',
        urlToImage: 'https://images.unsplash.com/photo-1549398342-1e839b5dc5c8?w=800',
        publishedAt: DateTime.now().subtract(const Duration(hours: 6)),
        content: '特斯拉汽车今日正式推送全自动驾驶软件FSD V12版本，这标志着自动驾驶技术的重大里程碑...',
      ),
      Article(
        source: const Source(
          id: 'arstechnica',
          name: 'Ars Technica',
        ),
        author: 'David Liu',
        title: '谷歌Gemini Ultra在基准测试中超越GPT-4，成为最强AI模型',
        description: '最新测试结果显示，Gemini Ultra在多项AI基准测试中表现优于OpenAI的GPT-4，特别是在数学推理和代码生成方面。',
        url: 'https://deepmind.google/technologies/gemini/',
        urlToImage: 'https://images.unsplash.com/photo-1551288049-bebda4e38f71?w=800',
        publishedAt: DateTime.now().subtract(const Duration(hours: 8)),
        content: '谷歌最新发布的Gemini Ultra AI模型在多项行业基准测试中展现出卓越性能...',
      ),
      Article(
        source: const Source(
          id: 'mit-technology-review',
          name: 'MIT Technology Review',
        ),
        author: 'Jennifer Huang',
        title: '量子计算机实现1000个量子比特稳定性突破',
        description: 'IBM研究团队成功实现1000量子比特的稳定运行，量子纠错技术取得重大进展，商业化应用指日可待。',
        url: 'https://research.ibm.com/quantum',
        urlToImage: 'https://images.unsplash.com/photo-1635070041078-e363dbe005cb?w=800',
        publishedAt: DateTime.now().subtract(const Duration(hours: 12)),
        content: 'IBM研究院今日宣布在量子计算领域取得历史性突破，成功实现了1000个量子比特的稳定运行...',
      ),
      Article(
        source: const Source(
          id: 'reuters-tech',
          name: 'Reuters Tech',
        ),
        author: 'Robert Chang',
        title: '微软与OpenAI达成新协议：独家云计算合作延长至2030年',
        description: '微软宣布与OpenAI的合作协议延长至2030年，承诺投入100亿美元用于AI基础设施建设。',
        url: 'https://openai.com/blog/microsoft',
        urlToImage: 'https://images.unsplash.com/photo-1550439062-609e1531270e?w=800',
        publishedAt: DateTime.now().subtract(const Duration(hours: 14)),
        content: '微软公司今日宣布与人工智能研究实验室OpenAI达成战略合作协议的重大升级...',
      ),
      Article(
        source: const Source(
          id: 'venturebeat',
          name: 'VentureBeat',
        ),
        author: 'Emily Zhang',
        title: 'Meta发布Llama 3开源模型：性能媲美GPT-4，完全免费商用',
        description: 'Meta公司发布了Llama 3系列开源大语言模型，性能表现与GPT-4相当，并允许商业使用。',
        url: 'https://ai.meta.com/llama/',
        urlToImage: 'https://images.unsplash.com/photo-1677756119517-757a22e1c8c9?w=800',
        publishedAt: DateTime.now().subtract(const Duration(hours: 16)),
        content: 'Meta公司今日正式发布Llama 3系列开源大语言模型，这标志着开源AI发展的新纪元...',
      ),
      Article(
        source: const Source(
          id: 'tech-asia',
          name: 'Tech Asia',
        ),
        author: 'Kevin Wang',
        title: '比亚迪发布新一代刀片电池2.0：充电10分钟续航1000公里',
        description: '比亚迪革命性的刀片电池2.0技术将电动汽车充电时间缩短至10分钟，续航里程突破1000公里。',
        url: 'https://www.byd.com/global',
        urlToImage: 'https://images.unsplash.com/photo-1553966945-8b2e680c3c8c?w=800',
        publishedAt: DateTime.now().subtract(const Duration(hours: 18)),
        content: '比亚迪公司今日发布了革命性的刀片电池2.0技术，这一突破将彻底改变电动汽车行业的格局...',
      ),
      Article(
        source: const Source(
          id: 'ai-news',
          name: 'AI News',
        ),
        author: 'Sophie Li',
        title: '英伟达发布H200 GPU：AI训练速度提升90%，能效比翻倍',
        description: '英伟达最新H200数据中心GPU采用全新架构，在大语言模型训练方面性能表现卓越，预计下半年量产。',
        url: 'https://www.nvidia.com/data-center/h200/',
        urlToImage: 'https://images.unsplash.com/photo-1558618666-fcd25c85cd64?w=800',
        publishedAt: DateTime.now().subtract(const Duration(hours: 20)),
        content: '英伟达公司在GPU技术大会上发布了备受期待的H200数据中心图形处理器...',
      ),
      Article(
        source: const Source(
          id: 'china-tech-daily',
          name: 'China Tech Daily',
        ),
        author: 'Tom Zhao',
        title: '华为鸿蒙OS 5.0发布：生态系统应用突破500万',
        description: '华为正式发布鸿蒙操作系统5.0版本，系统性能提升30%，生态系统建设取得重大进展。',
        url: 'https://www.harmonyos.com/',
        urlToImage: 'https://images.unsplash.com/photo-1512941937669-90a1ac58773b?w=800',
        publishedAt: DateTime.now().subtract(const Duration(hours: 22)),
        content: '华为公司在今日的秋季发布会上正式推出了鸿蒙操作系统5.0版本，这标志着国产操作系统的重要里程碑...',
      ),
    ];
  }
}