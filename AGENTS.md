# Alert Me 项目规则

## 同一套 HTML 和 GitHub Pages 测试入口

- App 主界面的源文件是本仓库的 `提醒首页-demo.html`。修改前，查看当前工作分支、原有逻辑和上一次可用版本。以现有 HTML 为基础做增量修改。
- Web 测试使用 [原 GitHub Pages](https://lynliu1982-oss.github.io/shiji-web-demo/)。对应仓库是 `lynliu1982-oss/shiji-web-demo`，发布入口为 `main` 分支的 `index.html`。以 App 的 HTML 为基础同步，同时保留浏览器的实时语音转写、已有提醒的本地存储和 GitHub Pages 路由。
- 用户要求 HTML 或网页确认时，把改动发布到原 GitHub Pages。等待 Pages 部署成功，在实际 URL 点击本次改动及受影响的原有功能，再把验证过的链接发给用户。沿用 `?v=<短提交号>` 标明本次版本。
- 订阅进入 GitHub Pages 的 `./onboarding/#paywall`。开发者菜单的重走引导进入 `./onboarding/`。iOS 继续使用应用内对应页面。
- 引导页各语言共用原版视频和结尾画面。引导文字的翻译以底部字幕显示，付费墙界面文案也跟随系统语言。
- 界面改动应保留已验收的提醒和待办、手动添加、筛选与拖动标签、周期、语音输入、设置、主题、引导和订阅入口。核对旧版的真实点击行为、现有数据和后端接口。避免用独立样板、提示文字或模拟权限替换这些入口。
- 区分浏览器和 iPhone 的实测结果。WeatherKit、系统日历与闹钟、原生语音及购买由 iPhone 测试包验证。浏览器无法提供的原生能力要在界面或交付说明中明确。

## iOS 发布与交接

- 使用 GitHub Actions 云端编译、签名和上传。用户要求先确认网页时，完成网页验收后再推进本次 TestFlight 发布。
- 报告 TestFlight 完成前，确认 App Store Connect 处理成功并分发到已有的 Alert Me Internal 内测组。提供版本、构建号和对应运行链接，注明仍待真机验证的事项。
- 完成一轮改动时，记录实际修改的分支和提交、可用测试链接、验证过的流程以及待测事项。将用户新确认且会反复使用的项目规则补到本文件。
